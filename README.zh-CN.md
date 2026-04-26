# Codex Usage Menu

在 macOS 菜单栏直接看 Codex 剩余额度。

| 功能 | 说明 |
| --- | --- |
| 用量查看 | 一眼看到 Codex 剩余额度 |
| 短期重置 | 显示短窗口重置时间 |
| 周期重置 | 显示周窗口重置日期 |
| 自动刷新 | 每分钟更新一次 |
| 本地读取 | 读取 Mac 上的 Codex 会话文件 |

## 这是什么

Codex Usage Menu 是一个 macOS 菜单栏小工具。

它把 Codex 的短窗口和周窗口剩余额度显示在屏幕右上角。你不用打开 Codex，也不用翻日志，就能知道当前还能安排多少工作。

## 安装

```bash
git clone https://github.com/fresh-claw/codex-usage-menu.git
cd codex-usage-menu
zsh scripts/install.sh
```

## 使用

安装后看 macOS 菜单栏。

```text
93%@17:48 83%@04/29
```

含义：

| 内容 | 含义 |
| --- | --- |
| `93%@17:48` | 短窗口还剩 93%，17:48 重置 |
| `83%@04/29` | 周窗口还剩 83%，04/29 重置 |

## 删除

```bash
zsh scripts/uninstall.sh
```

## 安全

它读取本机 Codex 会话文件，不需要服务器、密码、Token 或云账号。
