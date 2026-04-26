#!/bin/zsh

set -euo pipefail

PLIST_PATH="$HOME/Library/LaunchAgents/dev.codex-usage-menu.plist"
INSTALL_DIR="$HOME/Library/Application Support/CodexUsageMenu"
USER_ID=$(id -u)

launchctl bootout "gui/$USER_ID" "$PLIST_PATH" >/dev/null 2>&1 || true
pkill -f "$INSTALL_DIR/CodexUsageMenu.app/Contents/MacOS/CodexUsageMenu" >/dev/null 2>&1 || true
rm -f "$PLIST_PATH"

echo "Removed Codex Usage Menu"
