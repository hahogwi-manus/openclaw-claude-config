#!/bin/bash
# Quick check Claude monitoring status
# Usage: check-claude-status.sh

echo "=== Claude Monitor Status ==="

# Check if monitor is running
if [ -f /tmp/claude-monitor.pid ]; then
    PID=$(cat /tmp/claude-monitor.pid)
    if ps -p "$PID" > /dev/null 2>&1; then
        echo "✅ Monitor running (PID: $PID)"
    else
        echo "❌ Monitor not running"
    fi
else
    echo "❌ Monitor PID file not found"
fi

echo ""
echo "=== Current Status ==="
if [ -f /tmp/claude-status.json ]; then
    cat /tmp/claude-status.json | jq . 2>/dev/null || cat /tmp/claude-status.json
else
    echo "No status file"
fi

echo ""
echo "=== Active Alerts ==="
if [ -f /tmp/claude-alert.txt ] && [ -s /tmp/claude-alert.txt ]; then
    cat /tmp/claude-alert.txt | jq . 2>/dev/null || cat /tmp/claude-alert.txt
else
    echo "No active alerts"
fi

echo ""
echo "=== Tmux Sessions ==="
export SOCKET="/tmp/openclaw-tmux-sockets/tank90.sock"
tmux -S "$SOCKET" ls 2>/dev/null || echo "No tmux sessions"
