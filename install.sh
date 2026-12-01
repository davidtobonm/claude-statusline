#!/bin/bash
# Install this status line into Claude Code. settings.json points straight at
# the scripts in this folder (no copies, no links, so it works the same in
# Git Bash on Windows), and a SessionStart hook runs sync.sh so every session,
# on any machine and account, pulls and pushes changes to the repo.
# Keeps everything else in settings.json and leaves a backup. Needs bash, jq,
# perl and git. Run again any time; it is idempotent.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
dest="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
settings="$dest/settings.json"
mkdir -p "$dest"

command -v jq >/dev/null || { echo "jq is required (brew install jq / winget install jqlang.jq)" >&2; exit 1; }

# Older installs linked or copied the scripts into ~/.claude; drop those.
for f in statusline-command.sh statusline-lib.sh subagent-statusline.sh statusline-preview.sh; do
  if [ -L "$dest/$f" ]; then rm "$dest/$f"
  elif [ -e "$dest/$f" ]; then mv "$dest/$f" "$dest/$f.bak"; echo "moved old $dest/$f to $f.bak"; fi
done

[ -f "$settings" ] || echo '{}' > "$settings"
cp "$settings" "$settings.bak-statusline"
sync_cmd="bash '$here/sync.sh' >/dev/null 2>&1 &"
tmp=$(mktemp)
jq --arg d "$here" --arg sync "$sync_cmd" '
  .statusLine = {type: "command", command: "bash '\($d)/statusline-command.sh'"}
  | .subagentStatusLine = {type: "command", command: "bash '\($d)/subagent-statusline.sh'"}
  | .hooks.SessionStart = (
      [(.hooks.SessionStart // [])[] | select(any(.hooks[]?; .command | contains("claude-statusline") and contains("sync.sh")) | not)]
      + [{hooks: [{type: "command", command: $sync, timeout: 30}]}])
' "$settings" > "$tmp" && mv "$tmp" "$settings"

echo "Installed from $here into $settings (backup: settings.json.bak-statusline)."
echo "Preview every color: bash '$here/statusline-preview.sh'"
