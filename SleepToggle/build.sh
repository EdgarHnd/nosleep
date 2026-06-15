#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/dist/NoSleepBar.app"
CONTENTS="$APP/Contents"
MACOS="$CONTENTS/MacOS"
CACHE="$ROOT/.build/ModuleCache"
ARCH="$(/usr/bin/uname -m)"

mkdir -p "$MACOS" "$CACHE"
cp "$ROOT/Info.plist" "$CONTENTS/Info.plist"

/usr/bin/xcrun swiftc \
    -O \
    -parse-as-library \
    -module-cache-path "$CACHE" \
    -target "$ARCH-apple-macos13.0" \
    -framework Cocoa \
    "$ROOT/NoSleepBar.swift" \
    -o "$MACOS/NoSleepBar"

chmod +x "$MACOS/NoSleepBar"

echo "Built $APP"
