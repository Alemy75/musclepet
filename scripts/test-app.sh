#!/usr/bin/env bash
# Regenerates the Xcode project and runs the app tests on the first available
# iPhone simulator. Prints the test summary; the full log goes to $LOG.
set -uo pipefail
cd "$(dirname "$0")/.."

LOG="${LOG:-/tmp/musclepet-test-app.log}"
xcodegen generate -q || exit 1
xcodebuild test -project MusclePet.xcodeproj -scheme MusclePet \
  -destination "$(scripts/sim-destination.sh)" > "$LOG" 2>&1
status=$?

grep -E "error:|✘ Test|Test run with|TEST SUCCEEDED|TEST FAILED|BUILD FAILED" "$LOG" | sort -u
exit $status
