#!/bin/bash
# Status line, Tokyo style, two lines:
#   1  torii seal, model, effort, folder, branch (● when tracked files changed),
#      on segments joined by slanted brush strokes
#   2  ctx as a bowl of ramen noodles · 5h as cherry blossom left on the branch
#      and the time to its reset · 7d as the Shinkansen from Tokyo to Kyoto, past Fuji
# Colors keep their meaning: model and effort colors; ctx by tokens; 5h and
# 7d by pace (statusline-lib.sh).
input=$(cat)

# Inside Herdr (HC_TERMINAL_ID set), leave this session's usage for the
# agent-usage mod: ~/.local/state/herdr-agent-usage/<terminal>.json. Outside Herdr: nothing.
case "$HC_TERMINAL_ID" in ''|*[!A-Za-z0-9]*) ;; *)
  d="$HOME/.local/state/herdr-agent-usage"; f="$d/$HC_TERMINAL_ID.json"
  cfg="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; cj="${CLAUDE_CONFIG_DIR:+$CLAUDE_CONFIG_DIR/.claude.json}"
  acct=$(jq -c '.oauthAccount | {email: .emailAddress, plan: .planDisplayName}' "${cj:-$HOME/.claude.json}" 2>/dev/null)
  mkdir -p "$d" && echo "$input" | jq -c --arg dir "$cfg" --argjson acct "${acct:-null}" '{at: (now | floor), account: ({dir: $dir} + ($acct // {})), session: .session_id, model: .model.display_name,
    ctx: (.context_window.current_usage | if . then .input_tokens + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0) else null end),
    ctx_size: .context_window.context_window_size, rate_limits}' > "$f.tmp" 2>/dev/null && mv "$f.tmp" "$f" ;;
esac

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
G=$(rgb 120 115 130)

# ---- line 1
segs=("$VERMILION|$CREAM| $I_TORII ")
[ -n "$model" ] && segs+=("$(model_rgb "$model")|26 22 20|$B $model ")
[ -n "$effort" ] && segs+=("$AI|$(effort_rgb "$effort")| $effort ")
if [ -n "$dir" ]; then
  segs+=("$SUMI|$CREAM| $I_DIR $(basename "$dir") ")
  branch=$(git -C "$dir" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null \
    || git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    dirty=""
    [ -n "$(git -C "$dir" --no-optional-locks status --porcelain -uno 2>/dev/null | head -1)" ] && dirty=" ●"
    segs+=("28 26 32|$SAKURA| $I_BRANCH $branch$dirty ")
  fi
fi
segments "${segs[@]}"

# ---- line 2
parts=()
if [ -n "$ctx" ]; then
  lv=$(ctx_level "$ctx" "$ctx_window"); pct=$(( ctx / 6000 )); [ $pct -gt 100 ] && pct=100  # full at 600k
  parts+=("$(rgb 230 170 90)$I_RAMEN$R ctx $(noodles $pct $lv 8) $(rgb $(lvl_rgb $lv))$(fmt_k "$ctx")$R")
fi
if [ -n "$five" ]; then
  u=$(printf '%.0f' "$five"); lv=$(pace_level "$five" "$five_reset" 18000)
  petals=$(( 5 - $(n_of $u 5) ))
  left=""
  if [ -n "$five_reset" ]; then
    s=$(( five_reset - $(date +%s) )); [ $s -lt 0 ] && s=0
    [ $s -ge 3600 ] && left=" ${G}↻ $((s / 3600))h $(( s % 3600 / 60 ))m$R" || left=" ${G}↻ $((s / 60))m$R"
  fi
  parts+=("5h $(rgb $SAKURA)$(rep ✿ $petals)$(rgb 85 70 80)$(rep ❀ $((5 - petals)))$R $(rgb $(lvl_rgb $lv))$u%$R$left")
fi
if [ -n "$week" ]; then
  u=$(printf '%.0f' "$week"); lv=$(pace_level "$week" "$week_reset" 604800)
  p=$(n_of $u 15); trip=""
  for ((i = 0; i < 16; i++)); do
    if (( i == p )); then trip+="$B$(rgb 240 240 240)$I_TRAIN$R"
    elif (( i == 5 )); then trip+="$(rgb 170 190 230)$I_FUJI$R"
    elif (( i < p )); then trip+="$(rgb $(lvl_rgb $lv))━"
    else trip+="$(rgb 70 70 85)─"; fi
  done
  parts+=("7d $(rgb $GOLD)東京$R $trip$R $(rgb $GOLD)京都$R $(rgb $(lvl_rgb $lv))$u%$R")
fi
if [ ${#parts[@]} -gt 0 ]; then
  out=""
  for x in "${parts[@]}"; do [ -z "$out" ] && out="$x" || out="$out   $x"; done
  printf '\n %s╰%s %s' "$G" "$R" "$out"
fi
