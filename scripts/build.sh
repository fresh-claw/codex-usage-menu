#!/bin/zsh

set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(cd -- "$SCRIPT_DIR/.." && pwd)
SOURCE_DIR="$ROOT_DIR/Sources/CodexUsageMenu"
BUILD_DIR="$ROOT_DIR/build"
APP_DIR="$BUILD_DIR/CodexUsageMenu.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

mkdir -p "$MACOS_DIR"

swiftc \
  -O \
  -framework Cocoa \
  "$SOURCE_DIR/CodexUsageMenu.swift" \
  -o "$MACOS_DIR/CodexUsageMenu"

cp "$SOURCE_DIR/Info.plist" "$CONTENTS_DIR/Info.plist"
codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true

echo "$APP_DIR"
