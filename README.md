# Codex Usage Menu

See your Codex usage in the macOS menu bar.

| Feature | What it does |
| --- | --- |
| Usage View | Shows remaining Codex usage at a glance |
| Reset Time | Shows when the short window resets |
| Reset Date | Shows when the weekly window resets |
| Fast Refresh | Updates the number every minute |
| Local First | Reads local Codex session files on your Mac |

## What this is

Codex Usage Menu is a small macOS menu bar app for people who use Codex often.

It shows two simple numbers in the top-right menu bar: the remaining short-window usage and the remaining weekly usage. You can see the number without opening Codex, searching logs, or checking account pages.

## When it is useful

Use it when Codex usage matters during the work day. It helps you decide whether to start a large task now, wait for the short reset, or keep capacity for later work.

## Install

```bash
git clone https://github.com/fresh-claw/codex-usage-menu.git
cd codex-usage-menu
zsh scripts/install.sh
```

## Use

After install, look at the macOS menu bar.

Example:

```text
93%@17:48 83%@04/29
```

This means:

| Part | Meaning |
| --- | --- |
| `93%@17:48` | 93% remains until the short window resets at 17:48 |
| `83%@04/29` | 83% remains until the weekly window resets on 04/29 |

## Remove

```bash
zsh scripts/uninstall.sh
```

## Language

- [中文](README.zh-CN.md)
- [日本語](README.ja.md)
- [한국어](README.ko.md)
- [Español](README.es.md)
- [Français](README.fr.md)
- [Deutsch](README.de.md)

## Security

The app reads local Codex session files from your Mac. It does not need a server, password, token, or cloud account.
