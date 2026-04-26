# Codex Usage Menu

macOS 메뉴 막대에서 Codex 남은 사용량을 확인합니다.

| Feature | What it does |
| --- | --- |
| Usage View | 남은 사용량을 표시 |
| Reset Time | 짧은 사용 구간의 리셋 시간을 표시 |
| Reset Date | 주간 사용 구간의 리셋 날짜를 표시 |
| Fast Refresh | 1분마다 업데이트 |
| Local First | Mac의 Codex 세션 파일을 읽음 |

## What this is

Codex Usage Menu is a small macOS menu bar app.

It shows Codex usage in the top-right menu bar, so you can plan work without opening Codex or reading logs.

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
