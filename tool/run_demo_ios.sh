#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

device="${1:-$(xcrun simctl list devices booted -j | python3 -c 'import json,sys; d=[x for v in json.load(sys.stdin)["devices"].values() for x in v if x["state"]=="Booted"]; print(d[0]["udid"] if d else "")')}"
if [ -z "$device" ]; then
  echo "No booted simulator. Boot one in Simulator.app, or pass a UDID." >&2
  exit 1
fi

echo "Building demo mode for simulator $device..."
xcodebuild \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination "platform=iOS Simulator,id=$device" \
  -derivedDataPath build/demo-derived \
  FLUTTER_TARGET=demo/main.dart \
  build | grep -E ": error: |\*\* BUILD" || true

app="build/demo-derived/Build/Products/Debug-iphonesimulator/Runner.app"
if [ ! -d "$app" ]; then
  echo "Build failed; run the xcodebuild command above without the grep to see why." >&2
  exit 1
fi

xcrun simctl install "$device" "$app"
xcrun simctl launch "$device" com.house.app
echo "House demo is running. Restarting the app resets the sample data."
