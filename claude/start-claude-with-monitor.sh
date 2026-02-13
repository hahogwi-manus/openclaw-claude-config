#!/bin/bash
# Start Claude Code with monitoring
# Usage: start-claude-with-monitor.sh "task description"

TASK="$1"
SESSION_NAME="claude-$(date +%s)"
SOCKET_DIR="${TMPDIR:-/tmp}/openclaw-tmux-sockets"
SOCKET="$SOCKET_DIR/tank90.sock"

# Create socket directory
mkdir -p "$SOCKET_DIR"

# Start tmux session
tmux -S "$SOCKET" new-session -d -s "$SESSION_NAME"

# Start monitoring in background
/home/hahogwi/.claude/claude-monitor.sh "$SESSION_NAME" &
MONITOR_PID=$!

# Store monitor PID
echo $MONITOR_PID > /tmp/claude-monitor.pid

# Start Claude Code with task
tmux -S "$SOCKET" send-keys -t "$SESSION_NAME" "cd ~/ai_projects && claude '$TASK'" Enter

echo "Session: $SESSION_NAME"
echo "Monitor PID: $MONITOR_PID"
echo "Socket: $SOCKET"
echo ""
echo "To check status:"
echo "  cat /tmp/claude-status.json"
echo "  cat /tmp/claude-alert.txt"
