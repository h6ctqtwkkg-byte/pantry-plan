#!/bin/bash
# DIAGNOSTIC ONLY: narrows down why `xcodebuild test` stalls before any test runs.
# Changes nothing global: no xcode-select, no license, no installs, no simulator erase/reset,
# no security settings. Only boots the chosen simulator and installs/launches the app on it.
# Usage: DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer SIM_ID=<udid> ios/scripts/diagnose-tests.sh
set -uo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode-beta.app/Contents/Developer}"
LOGS="build/logs"; mkdir -p "$LOGS"; OUT="$LOGS/diagnose.log"; : > "$OUT"
DERIVED="build/DerivedData"
LIMIT="${LIMIT:-240}"   # seconds before the test step is stopped
say() { echo "$@" | tee -a "$OUT"; }
run() { say "\$ $*"; "$@" >>"$OUT" 2>&1; local s=$?; say "  -> exit $s"; return $s; }

if [ -z "${SIM_ID:-}" ]; then
  SIM_ID=$(xcrun simctl list devices available | grep -E '^\s+iPhone' | head -1 | sed -E 's/.*\(([0-9A-Fa-f-]{36})\).*/\1/')
fi
say "== 1. Read-only environment checks"
run xcodebuild -version
run xcodebuild -checkFirstLaunchStatus   # non-zero = Xcode first-launch components not installed (do NOT auto-install)
run /usr/sbin/DevToolsSecurity -status   # whether debugger attach is authorised for this user (read-only)
run xcrun simctl list runtimes
say "Simulator: $(xcrun simctl list devices | grep "$SIM_ID" | head -1 | sed -E 's/^ +//')"

say "== 2. Boot simulator and wait until fully booted"
xcrun simctl boot "$SIM_ID" >>"$OUT" 2>&1 || true
run xcrun simctl bootstatus "$SIM_ID" -b

say "== 3. Launch the built app WITHOUT a debugger (proves the app itself starts)"
APP="$DERIVED/Build/Products/Debug-iphonesimulator/PantryPlan.app"
if [ -d "$APP" ]; then
  run xcrun simctl install "$SIM_ID" "$APP"
  run xcrun simctl launch "$SIM_ID" local.pantryplan.PantryPlan
  sleep 3
  run xcrun simctl spawn "$SIM_ID" launchctl list | grep -i pantryplan >>"$OUT" 2>&1 || true
else
  say "  (no built app at $APP; run build-and-test.sh build first)"
fi

say "== 4. Run tests with the debugger detached (scheme PantryPlan-TestNoDebugger), ${LIMIT}s limit"
TLOG="$LOGS/test-nodebugger.log"
perl -e 'alarm shift; exec @ARGV' "$LIMIT" \
  xcodebuild -project PantryPlan.xcodeproj -scheme PantryPlan-TestNoDebugger -destination "platform=iOS Simulator,id=$SIM_ID" \
  -derivedDataPath "$DERIVED" CODE_SIGNING_ALLOWED=NO \
  -resultBundlePath "build/TestResults-nodebugger-$(date +%Y%m%d-%H%M%S).xcresult" test > "$TLOG" 2>&1
S=$?
say "  -> exit $S (142 = stopped by the ${LIMIT}s limit)"
grep -E "Executed [0-9]+ test|TEST (SUCCEEDED|FAILED)|error:|failed to bless|wait_for_debugger" "$TLOG" | sort | uniq -c | tee -a "$OUT"
say "Full logs: $OUT and $TLOG"
