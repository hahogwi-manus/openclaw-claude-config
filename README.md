# Claude Code + OpenClaw Configuration

This repository contains the configuration files for Claude Code integration with OpenClaw.

## Files

### Claude Code Configuration (`claude/`)
- `settings.json` - Permission settings and hooks
- `claude-monitor.sh` - Background monitoring script
- `start-claude-with-monitor.sh` - One-click start script
- `check-claude-status.sh` - Status checking tool
- `hooks/notify-agi.sh` - Stop hook for task completion

### OpenClaw Configuration (`openclaw/`)
- `AGENTS.md` - Code development workflow rules

## Setup

1. Copy `claude/` to `~/.claude/`
2. Copy `openclaw/AGENTS.md` to `~/.openclaw/workspace/`
3. Add your Kimi API key to `claude/config.json`

## Usage

After setup, you can trigger code development by saying:
- "开发一个xxx"
- "做一个xxx应用"
- "create a xxx app"

The system will automatically:
1. Start Claude Code in tmux
2. Launch background monitoring
3. Execute the development task
4. Report completion

## Features

- ✅ Automatic permission approval
- ✅ Background task monitoring
- ✅ Token-efficient status updates
- ✅ Multi-channel support (WebChat, Telegram, etc.)

Last updated: 2026-02-13
