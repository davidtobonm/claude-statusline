#!/bin/bash
# Install this status line into Claude Code: links the scripts into
# ~/.claude (so `git pull` here updates them) and sets statusLine and
# subagentStatusLine in ~/.claude/settings.json, keeping everything else.
# Needs bash, jq and perl. Run again any time; it is idempotent.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
dest="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
settings="$dest/settings.json"
mkdir -p "$dest"

command -v jq >/dev/null || { echo "jq is required (brew install jq)" >&2; exit 1; }

for f in statusline-command.sh statusline-lib.sh subagent-statusline.sh statusline-preview.sh; do
  if [ -e "$dest/$f" ] && [ ! -L "$dest/$f" ]; then
    mv "$dest/$f" "$dest/$f.bak"
    echo "backed up $dest/$f -> $f.bak"
  fi
  ln -sf "$here/$f" "$dest/$f"
done

[ -f "$settings" ] || echo '{}' > "$settings"
cp "$settings" "$settings.bak-statusline"
tmp=$(mktemp)
jq --arg d "$dest" '
  .statusLine = {type: "command", command: "bash \($d)/statusline-command.sh"}
  | .subagentStatusLine = {type: "command", command: "bash \($d)/subagent-statusline.sh"}
' "$settings" > "$tmp" && mv "$tmp" "$settings"

echo "Installed into $dest (previous settings in settings.json.bak-statusline)."
echo "Preview every color: bash $dest/statusline-preview.sh"
