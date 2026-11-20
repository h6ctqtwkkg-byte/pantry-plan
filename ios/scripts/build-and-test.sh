#!/bin/bash
# Build, test and (optionally) run Pantry Plan in an iPhone simulator.
# Uses Xcode-beta without changing the global xcode-select setting.
# Usage:  ios/scripts/build-and-test.sh [build|test|run|all]   (default: all)
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode-beta.app/Contents/Developer}"
ACTION="${1:-all}"
LOGS="build/logs"; mkdir -p "$LOGS"
DERIVED="build/DerivedData"

echo "== Xcode"; xcodebuild -version

# First available iPhone simulator (override with SIM_ID=<udid>).
if [ -z "${SIM_ID:-}" ]; then
  SIM_ID=$(xcrun simctl list devices available | grep -E '^\s+iPhone' | head -1 | sed -E 's/.*\(([0-9A-Fa-f-]{36})\).*/\1/')
fi
if [ -z "$SIM_ID" ]; then echo "No available iPhone simulator. Add one in Xcode > Settings > Components/Platforms."; exit 2; fi
echo "== Simulator: $(xcrun simctl list devices | grep "$SIM_ID" | head -1 | sed -E 's/^ +//')"
DEST="platform=iOS Simulator,id=$SIM_ID"
COMMON=(-project PantryPlan.xcodeproj -scheme PantryPlan -destination "$DEST" -derivedDataPath "$DERIVED" CODE_SIGNING_ALLOWED=NO)

if [ "$ACTION" = build ] || [ "$ACTION" = all ] || [ "$ACTION" = run ]; then
  echo "== Build (log: $LOGS/build.log)"
  xcodebuild "${COMMON[@]}" build 2>&1 | tee "$LOGS/build.log" | grep -E "error:|warning: .*PantryPlan|BUILD (SUCCEEDED|FAILED)" || true
  grep -q "BUILD SUCCEEDED" "$LOGS/build.log" || { echo "Build failed. Errors:"; grep -E "error:" "$LOGS/build.log" | sort -u; exit 1; }
fi

if [ "$ACTION" = test ] || [ "$ACTION" = all ]; then
  echo "== Test (log: $LOGS/test.log)"
  set +e
  xcodebuild "${COMMON[@]}" -resultBundlePath "build/TestResults-$(date +%Y%m%d-%H%M%S).xcresult" test 2>&1 | tee "$LOGS/test.log" \
    | grep -E "error:|Test Case .*(passed|failed)|Executed [0-9]+ test|TEST (SUCCEEDED|FAILED)|XCTAssert"
  STATUS=${PIPESTATUS[0]}
  set -e
  [ "$STATUS" -eq 0 ] || { echo "Tests failed (exit $STATUS). See $LOGS/test.log"; exit 1; }
fi

if [ "$ACTION" = run ] || [ "$ACTION" = all ]; then
  echo "== Run in simulator"
  APP="$DERIVED/Build/Products/Debug-iphonesimulator/PantryPlan.app"
  xcrun simctl boot "$SIM_ID" 2>/dev/null || true
  open -a "$DEVELOPER_DIR/Applications/Simulator.app"
  xcrun simctl install "$SIM_ID" "$APP"
  xcrun simctl launch "$SIM_ID" local.pantryplan.PantryPlan
  sleep 3
  xcrun simctl io "$SIM_ID" screenshot "build/launch-screenshot.png" && echo "Screenshot: ios/build/launch-screenshot.png"
fi
echo "== Done"
