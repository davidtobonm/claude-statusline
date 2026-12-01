#!/bin/bash
# Keep this repo the one copy of the status line on every machine and account:
# pull what other machines pushed, commit what changed here, push it.
# Runs from a SessionStart hook (install.sh adds it) in the background, and by
# hand any time: bash sync.sh. Logs to sync.log next to it (ignored by git).
here="$(cd "$(dirname "$0")" && pwd)"
log="$here/sync.log"
{
  echo "== $(date '+%Y-%m-%d %H:%M:%S') $(whoami)@$(scutil --get LocalHostName 2>/dev/null || hostname -s)"
  cd "$here" || exit 1
  if [ -n "$(git status --porcelain)" ]; then
    git add -A
    git commit -qm "Status line changes from $(whoami)@$(scutil --get LocalHostName 2>/dev/null || hostname -s)" && echo "committed local changes"
  fi
  git pull -q --rebase || { echo "pull failed; resolve by hand"; git rebase --abort 2>/dev/null; exit 1; }
  git push -q 2>&1 && echo "in sync"
} >> "$log" 2>&1
# keep the log short
tail -n 200 "$log" > "$log.tmp" && mv "$log.tmp" "$log"
