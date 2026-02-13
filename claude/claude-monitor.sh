#!/bin/bash
# Claude Code Monitor - Background monitoring for Claude tasks
# Created: 2026-02-13
# Usage: ./claude-monitor.sh <session-name>

SESSION_NAME="${1:-claude-task}"
SOCKET_DIR="${TMPDIR:-/tmp}/openclaw-tmux-sockets"
SOCKET="$SOCKET_DIR/tank90.sock"
ALERT_FILE="/tmp/claude-alert.txt"
STATUS_FILE="/tmp/claude-status.json"
CHECK_INTERVAL=10

# Ensure socket directory exists
mkdir -p "$SOCKET_DIR"

# Clear previous alerts
> "$ALERT_FILE"

echo "[Monitor] Starting monitoring for session: $SESSION_NAME"
echo "[Monitor] Socket: $SOCKET"
echo "[Monitor] Check interval: ${CHECK_INTERVAL}s"

# Function to send alert
send_alert() {
    local level="$1"
    local message="$2"
    local timestamp=$(date -Iseconds)
    
    cat > "$ALERT_FILE" << EOF
{
  "timestamp": "$timestamp",
  "session": "$SESSION_NAME",
  "level": "$level",
  "message": $(echo "$message" | jq -Rs '.'),
  "needs_action": true
}
EOF
    
    echo "[Monitor] ALERT [$level]: $message"
    
    # Optional: Trigger OpenClaw wake event
    # openclaw system event --text "Claude needs attention: $level" --mode now 2>/dev/null || true
}

# Function to clear alert
clear_alert() {
    if [ -f "$ALERT_FILE" ]; then
        > "$ALERT_FILE"
    fi
}

# Function to update status
update_status() {
    local status="$1"
    local details="$2"
    local timestamp=$(date -Iseconds)
    
    cat > "$STATUS_FILE" << EOF
{
  "timestamp": "$timestamp",
  "session": "$SESSION_NAME",
  "status": "$status",
  "details": $(echo "$details" | jq -Rs '.')
}
EOF
}

# Main monitoring loop
while true; do
    # Check if tmux session exists
    if ! tmux -S "$SOCKET" has-session -t "$SESSION_NAME" 2>/dev/null; then
        echo "[Monitor] Session $SESSION_NAME not found, waiting..."
        sleep $CHECK_INTERVAL
        continue
    fi
    
    # Capture last 30 lines of output
    OUTPUT=$(tmux -S "$SOCKET" capture-pane -p -t "$SESSION_NAME" -S -30 2>/dev/null)
    
    # Check for various signals
    
    # 1. Needs input/permission (high priority)
    if echo "$OUTPUT" | grep -qE "⎿[[:space:]]*\?"; then
        QUESTION=$(echo "$OUTPUT" | grep -A 2 "⎿" | tail -3)
        send_alert "need_input" "$QUESTION"
        update_status "waiting_input" "Claude needs user decision"
    
    # 2. Error occurred
    elif echo "$OUTPUT" | grep -qE "⎿[[:space:]]*Error:"; then
        ERROR=$(echo "$OUTPUT" | grep -A 2 "Error:" | tail -3)
        send_alert "error" "$ERROR"
        update_status "error" "An error occurred"
    
    # 3. Warning
    elif echo "$OUTPUT" | grep -qE "⎿[[:space:]]*Warning:"; then
        WARNING=$(echo "$OUTPUT" | grep -A 2 "Warning:" | tail -3)
        send_alert "warning" "$WARNING"
        update_status "warning" "Warning issued"
    
    # 4. Task completed
    elif echo "$OUTPUT" | grep -qE "(Cooked|Done|Finished|Completed)"; then
        clear_alert
        update_status "completed" "Task finished successfully"
        echo "[Monitor] Task completed detected"
    
    # 5. Normal working state
    elif echo "$OUTPUT" | grep -qE "(Kneading|Tinkering|Cooking|Blanching|Drizzling)"; then
        clear_alert
        update_status "working" "Claude is processing..."
        # Silent - no alert
    
    # 6. Executing actions
    elif echo "$OUTPUT" | grep -qE "(Write|Bash|Edit|Read)\("; then
        clear_alert
        update_status "executing" "Claude is executing actions"
        # Silent - no alert
    fi
    
    sleep $CHECK_INTERVAL
done
