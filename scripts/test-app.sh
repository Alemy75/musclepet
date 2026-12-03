#!/usr/bin/env bash
# Regenerates the Xcode project and runs the app tests on the first available
# iPhone simulator. Prints the test summary; the full log goes to $LOG.
# Extra arguments go to xcodebuild, e.g. `scripts/test-app.sh -only-testing:MusclePetTests`.
#
# A simulator that is still finishing its boot (first boots of a freshly installed
# runtime take a while) can refuse to launch the test host with "Application failed
# preflight checks (Busy)". So the script waits for a full boot first, and if the
# launch is still refused it waits again and retries, up to two more times.
set -uo pipefail
cd "$(dirname "$0")/.."

LOG="${LOG:-/tmp/musclepet-test-app.log}"
xcodegen generate -q || exit 1
destination="$(scripts/sim-destination.sh)" || exit 1
udid="${destination##*id=}"

run_tests() {
  xcrun simctl bootstatus "$udid" -b > /dev/null 2>&1
  xcodebuild test -project MusclePet.xcodeproj -scheme MusclePet -destination "$destination" "$@" > "$LOG" 2>&1
}

run_tests "$@"
status=$?
for attempt in 2 3; do
  if [ $status -eq 0 ] || ! grep -q "failed preflight checks" "$LOG"; then break; fi
  echo "Симулятор занят (Busy), жду готовности и повторяю (попытка $attempt)…"
  run_tests "$@"
  status=$?
done

# Swift Testing summary ("Test run with …") and XCTest UI-test summary ("Executed N test(s)", skipping empty suites).
{
  grep -E "error:|✘ Test|Test run with|TEST SUCCEEDED|TEST FAILED|BUILD FAILED" "$LOG" | grep -vE "^\s"
  grep -E "Executed [1-9][0-9]* tests?," "$LOG" | tail -1 | sed -E 's/^[[:space:]]+//' | sed 's/^/UI: /'
} | sort -u
exit $status
