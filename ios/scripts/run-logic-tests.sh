#!/bin/bash
# Runs the native XCTest suite on the Mac host via Swift Package Manager (Package.swift).
# Exercises the same Core + AppModel sources the iOS app compiles, without the simulator
# test-host path that currently stalls (DTServiceHubClient "failed to bless service hub").
# Changes nothing global; all output stays under ios/build/.
set -uo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode-beta.app/Contents/Developer}"
LOGS="build/logs"; mkdir -p "$LOGS"
xcrun swift --version 2>&1 | tee "$LOGS/logic-tests.log"
xcrun swift test --jobs 2 --scratch-path build/spm 2>&1 | tee -a "$LOGS/logic-tests.log" \
  | grep -E "error:|failed|Executed [0-9]+ test|Test Suite 'All tests'"
S=${PIPESTATUS[0]}
echo "swift test exit $S. Full log: $LOGS/logic-tests.log"
exit $S
