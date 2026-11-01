#!/bin/sh
# Builds build/Menu Bar Fold.app with the Command Line Tools (no Xcode needed).
set -e
cd "$(dirname "$0")"
APP="build/Menu Bar Fold.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/"
swiftc -O -target arm64-apple-macos27.0 Sources/main.swift -o "$APP/Contents/MacOS/MenuBarFold"
codesign --force --sign - "$APP"
echo "built $APP"
