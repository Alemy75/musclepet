#!/usr/bin/env bash
# Prints an xcodebuild -destination for the first available iPhone simulator
# (newest iOS runtime first). Usage: -destination "$(scripts/sim-destination.sh)"
# SIM_UDID=<udid> picks a given simulator instead (e.g. the iPhone SE for small-screen checks).
set -euo pipefail

if [ -n "${SIM_UDID:-}" ]; then
  echo "platform=iOS Simulator,id=${SIM_UDID}"
  exit 0
fi

udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    if ".iOS-" not in runtime:
        continue
    for device in devices[runtime]:
        if device["name"].startswith("iPhone"):
            print(device["udid"])
            sys.exit(0)
sys.exit(1)
') || { echo "Нет iPhone-симулятора: скачайте платформу iOS в Xcode" >&2; exit 1; }

echo "platform=iOS Simulator,id=${udid}"
