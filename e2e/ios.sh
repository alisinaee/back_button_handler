#!/bin/bash
# The iOS edge swipe in every router, on a booted simulator:
#
#   (cd example && flutter build ios --simulator --debug -t integration_test/back_test.dart)
#   e2e/ios.sh <simulator id>
#
# `flutter test -d` finds the app through one line of the system log and waits
# forever when it misses that line. So this starts the app itself and waits for
# the file that the test writes.
set -euo pipefail

device=$1
app="$(dirname "$0")/../example/build/ios/iphonesimulator/Runner.app"
id=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")

xcrun simctl install "$device" "$app"
result="$(xcrun simctl get_app_container "$device" "$id" data)/tmp/back_test_result.txt"

# Only an app that gives no result is started again. A failed test is final.
for attempt in 1 2 3; do
  rm -f "$result"
  echo "Start $attempt"
  xcrun simctl launch --terminate-running-process "$device" "$id" --disable-vm-service-publication
  for ((second = 0; second < 180; second++)); do
    if [ -f "$result" ]; then
      echo "Result after $second seconds:"
      cat "$result"
      echo
      grep -q '^passed' "$result"
      exit
    fi
    sleep 1
  done
  echo "No result after 180 seconds. The last log lines of the app:"
  xcrun simctl spawn "$device" log show --last 4m --style compact \
    --predicate 'process == "Runner"' | tail -40 || true
done
exit 1
