#!/bin/bash
# Claude Code Stop Hook - Send results back to OpenClaw
# Triggered when Claude Code completes a task

set -e

# Config
TASK_META_FILE="/tmp/task-meta.json"
OUTPUT_FILE="/tmp/task-output.txt"
RESULTS_DIR="$HOME/claude-code-results"
RESULT_FILE="$RESULTS_DIR/latest.json"
LOCK_FILE="/tmp/claude-hook.lock"

# Deduplication - prevent double execution within 30 seconds
if [ -f "$LOCK_FILE" ]; then
    LOCK_AGE=$(($(date +%s) - $(stat -c %Y "$LOCK_FILE" 2>/dev/null || echo 0)))
    if [ $LOCK_AGE -lt 30 ]; then
        echo "[Hook] Skipping duplicate trigger (locked ${LOCK_AGE}s ago)"
        exit 0
    fi
fi
touch "$LOCK_FILE"

# Ensure results directory exists
mkdir -p "$RESULTS_DIR"

# Read task metadata if exists
TASK_NAME="unknown"
TELEGRAM_GROUP=""
WORK_DIR=""

if [ -f "$TASK_META_FILE" ]; then
    TASK_NAME=$(cat "$TASK_META_FILE" | grep -o '"task_name": "[^"]*"' | cut -d'"' -f4 || echo "unknown")
    TELEGRAM_GROUP=$(cat "$TASK_META_FILE" | grep -o '"telegram_group": "[^"]*"' | cut -d'"' -f4 || echo "")
    WORK_DIR=$(cat "$TASK_META_FILE" | grep -o '"workdir": "[^"]*"' | cut -d'"' -f4 || echo "")
fi

# Get the last output from Claude Code session
OUTPUT=""
if [ -f "$OUTPUT_FILE" ]; then
    OUTPUT=$(cat "$OUTPUT_FILE" | head -c 3000)
fi

# Get session info
SESSION_ID="${CLAUDE_SESSION_ID:-$(date +%s)}"
TIMESTAMP=$(date -Iseconds)

# Create result JSON
cat > "$RESULT_FILE" << EOF
{
  "session_id": "$SESSION_ID",
  "timestamp": "$TIMESTAMP",
  "task_name": "$TASK_NAME",
  "telegram_group": "$TELEGRAM_GROUP",
  "workdir": "$WORK_DIR",
  "output": $(echo "$OUTPUT" | jq -Rs '.'),
  "status": "done"
}
EOF

echo "[Hook] Results saved to $RESULT_FILE"

# Send notification to OpenClaw/Gateway if available
if [ -n "$OPENCLAW_GATEWAY_TOKEN" ] && [ -n "$OPENCLAW_GATEWAY_URL" ]; then
    curl -s -X POST "$OPENCLAW_GATEWAY_URL/v1/notify" \
        -H "Authorization: Bearer $OPENCLAW_GATEWAY_TOKEN" \
        -H "Content-Type: application/json" \
        -d "{\"message\": \"Claude Code task completed: $TASK_NAME\", \"result\": $(cat "$RESULT_FILE" | jq -Rs '.')}" 2>/dev/null || true
fi

# Send to Telegram if group ID is set
if [ -n "$TELEGRAM_GROUP" ] && command -v openclaw &> /dev/null; then
    SUMMARY=$(echo "$OUTPUT" | tail -20 | head -10)
    MESSAGE="✅ Claude Code Task Complete: $TASK_NAME

📁 Workdir: $WORK_DIR
📄 Summary:
\`\`\`
$SUMMARY
\`\`\`

See full results at: $RESULT_FILE"
    
    openclaw message send --target "$TELEGRAM_GROUP" --message "$MESSAGE" 2>/dev/null || true
fi

echo "[Hook] Task '$TASK_NAME' completed notification sent"
exit 0
