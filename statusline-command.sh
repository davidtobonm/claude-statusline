#!/bin/bash
# Status line: model (effort) · folder · branch · context % · 5h % · 7d %
# Colors: each model and effort level has its own; context and usage go
# green → yellow → orange → red as they fill.
input=$(cat)

j() { echo "$input" | jq -r "$1 // empty"; }
model=$(j '.model.display_name')
effort=$(j '.effort.level')
dir=$(j '.workspace.current_dir // .cwd')
ctx=$(j '.context_window.current_usage | if . then .input_tokens + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0) else null end')
ctx_window=$(j '.context_window.context_window_size')
five=$(j '.rate_limits.five_hour.used_percentage')
week=$(j '.rate_limits.seven_day.used_percentage')
five_reset=$(j '.rate_limits.five_hour.resets_at')
week_reset=$(j '.rate_limits.seven_day.resets_at')

source "$(dirname "$0")/statusline-lib.sh"

parts=()
[ -n "$model" ] && parts+=("$(model_effort "$model" "$effort")")

if [ -n "$dir" ]; then
  parts+=("$(basename "$dir")")
  branch=$(git -C "$dir" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null \
    || git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  [ -n "$branch" ] && parts+=("$(rgb 140 160 170)$branch$R")
fi

[ -n "$ctx" ] && parts+=("$(ctx_text "$ctx" "$ctx_window")")
[ -n "$five" ] && parts+=("$(pace_pct 5h "$five" "$five_reset" 18000)")
[ -n "$week" ] && parts+=("$(pace_pct 7d "$week" "$week_reset" 604800)")

out=""
for p in "${parts[@]}"; do
  [ -z "$out" ] && out="$p" || out="$out$DIM · $R$p"
done
printf '%s' "$out"

