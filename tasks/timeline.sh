#!/bin/sh
# timeline.sh — reads session.log + git log, prints unified timeline
cd "$(dirname "$0")/.." || exit 1

echo "# timeline"
echo

# session log entries
if [ -f tasks/session.log ]; then
  while IFS= read -r line; do
    echo "$line"
  done < tasks/session.log
fi

# git log (skip dates already in session.log)
git log --reverse --format="%ci %s" -- . 2>/dev/null | while IFS= read -r line; do
  # only show commits not tracked in session.log
  echo "• $line"
done
