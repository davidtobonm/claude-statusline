#!/bin/bash
# Shared colors for statusline-command.sh and subagent-statusline.sh.
# Effort colors are the /effort picker's own (dark theme): low warning,
# medium success, high permission, xhigh autoAccept; max, an animated rainbow
# there, is its static red. No animation.

R=$'\033[0m'; DIM=$'\033[2m'
c() { printf '\033[38;5;%sm' "$1"; }
rgb() { printf '\033[38;2;%s;%s;%sm' "$1" "$2" "$3"; }

# Muted palette: Claude Code's own rainbow tones (dark theme).
P_GREEN="145 200 130"; P_YELLOW="250 195 95"; P_ORANGE="245 139 87"; P_RED="235 95 87"
P_BLUE="130 170 220"; P_INDIGO="155 130 200"; P_VIOLET="200 130 180"; P_GREY="160 160 160"

model_color() {
  case "$(echo "$1" | tr '[:upper:]' '[:lower:]')" in
    *fable*)  rgb $P_VIOLET ;;
    *opus*)   rgb 215 119 87 ;;  # Anthropic orange
    *sonnet*) rgb $P_BLUE ;;
    *haiku*)  rgb $P_GREEN ;;
    *)        rgb $P_GREY ;;
  esac
}

# effort_text <level> <text>: the text painted as /effort paints the level.
effort_text() {
  local lvl=$1 t=$2
  case "$lvl" in
    low)    printf '%s%s%s' "$(rgb 255 193 7)" "$t" "$R" ;;
    medium) printf '%s%s%s' "$(rgb 78 186 101)" "$t" "$R" ;;
    high)   printf '%s%s%s' "$(rgb 177 185 249)" "$t" "$R" ;;
    xhigh)  printf '%s%s%s' "$(rgb 175 135 255)" "$t" "$R" ;;
    max)    printf '%s%s%s' "$(rgb $P_RED)" "$t" "$R" ;;
    *)      printf '%s' "$t" ;;
  esac
}

# Context, judged by tokens: models lose quality well before a 1M window
# fills, so green under 300k, yellow under 450k, orange under 600k, red from
# 600k. A small window also turns by share (50 / 70 / 85 %); the worse wins.
ctx_level() {  # tokens window -> GREEN|YELLOW|ORANGE|RED
  awk -v t="$1" -v w="${2:-0}" 'BEGIN {
    l = (t >= 600000) ? 3 : (t >= 450000) ? 2 : (t >= 300000) ? 1 : 0
    if (w > 0) { p = t * 100 / w; q = (p >= 85) ? 3 : (p >= 70) ? 2 : (p >= 50) ? 1 : 0; if (q > l) l = q }
    split("GREEN YELLOW ORANGE RED", n, " "); print n[l + 1] }'
}
fmt_k() { if [ "$1" -ge 1000 ]; then printf '%sk' $(( ($1 + 500) / 1000 )); else printf '%s' "$1"; fi; }
ctx_text() {  # tokens window
  local v="P_$(ctx_level "$1" "$2")"
  printf '%sctx %s%s' "$(rgb ${!v})" "$(fmt_k "$1")" "$R"
}

model_effort() {  # name effort
  local s; s="$(model_color "$1")$1$R"
  [ -n "$2" ] && s="$s $(effort_text "$2" "($2)")"
  printf '%s' "$s"
}

# claude-sonnet-5-5 -> Sonnet 5.5; opus -> Opus
model_name() {
  echo "$1" | sed -E 's/^claude-//; s/-([0-9]+)-([0-9]+).*$/ \1.\2/' \
    | awk '{ $1 = toupper(substr($1,1,1)) substr($1,2); print }'
}

# Usage windows are judged by pace: used % against the share of the window
# already elapsed. pace = used / elapsed; ≤1 green (on or under pace),
# ≤1.25 yellow, ≤1.5 orange, above red; 90 %+ is red whatever the pace.
# Elapsed counts as at least 5 % so a fresh window does not divide by ~0.
pace_pct() {  # label used resets_at window_seconds
  local p color
  p=$(printf '%.0f' "$2")
  color=$(awk -v u="$2" -v r="$3" -v w="$4" -v now="$(date +%s)" 'BEGIN {
    if (r == "") { e = 1 } else { e = 1 - (r - now) / w }
    if (e < 0.05) e = 0.05; if (e > 1) e = 1
    pace = (u / 100) / e
    if (u >= 90 || pace > 1.5) print "RED"
    else if (pace > 1.25) print "ORANGE"
    else if (pace > 1.0) print "YELLOW"
    else print "GREEN" }')
  local v="P_$color"; printf '%s%s %s%%%s' "$(rgb ${!v})" "$1" "$p" "$R"
}
