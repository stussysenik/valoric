#!/usr/bin/env zsh
# Lightweight progress tracking helper for manual summarization before /clear
# Usage: ./tasks/progress.sh "Milestone summary"

PROGRESS_FILE="tasks/progress.md"

if [[ ! -f "$PROGRESS_FILE" ]]; then
    cat <<'EOF' > "$PROGRESS_FILE"
# Project Progress & State Ledger

## Core Objectives & Roadmap State
- Current Horizon: Active development
- Gate Status: Passing

## Recent Milestone Notes
EOF
fi

if [[ -n "$1" ]]; then
    TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")
    echo "\n### [$TIMESTAMP] $1" >> "$PROGRESS_FILE"
    echo "[✓] Recorded progress note to $PROGRESS_FILE"
else
    echo "=== Current Progress Ledger ($PROGRESS_FILE) ==="
    cat "$PROGRESS_FILE"
    echo "================================================="
fi
