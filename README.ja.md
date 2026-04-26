# Codex Usage Menu

macOS のメニューバーで Codex の残り使用量を確認できます。

| 機能 | 内容 |
| --- | --- |
| Usage View | 残り使用量を表示 |
| Reset Time | 短い利用枠のリセット時刻を表示 |
| Reset Date | 週間利用枠のリセット日を表示 |
| Fast Refresh | 1 分ごとに更新 |
| Local First | Mac 上の Codex セッションを読む |

## What this is

Codex Usage Menu is a small menu bar app for macOS.

It shows the remaining Codex usage in the top-right menu bar, so you can plan work without opening Codex or reading logs.

## Install

```bash
git clone https://github.com/fresh-claw/codex-usage-menu.git
cd codex-usage-menu
zsh scripts/install.sh
```

## Use

```text
93%@17:48 83%@04/29
```

## Remove

```bash
zsh scripts/uninstall.sh
```
