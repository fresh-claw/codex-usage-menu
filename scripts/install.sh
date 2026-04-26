#!/bin/zsh

set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(cd -- "$SCRIPT_DIR/.." && pwd)
APP_DIR=$("$ROOT_DIR/scripts/build.sh")
INSTALL_DIR="$HOME/Library/Application Support/CodexUsageMenu"
INSTALLED_APP="$INSTALL_DIR/CodexUsageMenu.app"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
PLIST_PATH="$LAUNCH_AGENTS_DIR/dev.codex-usage-menu.plist"
LOG_DIR="$INSTALL_DIR/logs"
LABEL="dev.codex-usage-menu"
USER_ID=$(id -u)

mkdir -p "$INSTALL_DIR" "$LOG_DIR" "$LAUNCH_AGENTS_DIR"
rm -rf "$INSTALLED_APP"
cp -R "$APP_DIR" "$INSTALLED_APP"

plutil -create xml1 "$PLIST_PATH"
plutil -replace Label -string "$LABEL" "$PLIST_PATH"
plutil -replace ProgramArguments -json "[\"$INSTALLED_APP/Contents/MacOS/CodexUsageMenu\"]" "$PLIST_PATH"
plutil -replace ProcessType -string "Interactive" "$PLIST_PATH"
plutil -replace RunAtLoad -bool true "$PLIST_PATH"
plutil -replace KeepAlive -bool true "$PLIST_PATH"
plutil -replace StandardOutPath -string "$LOG_DIR/stdout.log" "$PLIST_PATH"
plutil -replace StandardErrorPath -string "$LOG_DIR/stderr.log" "$PLIST_PATH"

launchctl bootout "gui/$USER_ID" "$PLIST_PATH" >/dev/null 2>&1 || true
pkill -f "$INSTALLED_APP/Contents/MacOS/CodexUsageMenu" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$USER_ID" "$PLIST_PATH"
launchctl kickstart -k "gui/$USER_ID/$LABEL"

echo "Installed Codex Usage Menu"
