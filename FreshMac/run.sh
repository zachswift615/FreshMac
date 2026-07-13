#!/bin/bash
# Build FreshMac, refresh the .app bundle with the new binary, and launch it.
set -e
cd "$(dirname "$0")"

echo "Building FreshMac…"
swift build

BIN=".build/debug/FreshMac"
APP="FreshMac.app"

# Refresh the bundle's executable with the freshly built binary.
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/FreshMac"

echo "Launching FreshMac…"
# Quit any running copy so you always see the new build, then open the bundle.
osascript -e 'tell application "System Events" to set procs to (name of processes)' >/dev/null 2>&1 || true
pkill -x FreshMac >/dev/null 2>&1 || true
sleep 0.3
open "$APP"
