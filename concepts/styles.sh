#!/bin/bash
# Status line concepts: every style over the same data, three states each
# (calm, mid, hot); the middle state also shows subagent rows and background
# shells as they would sit under the bar.
#   bash concepts/styles.sh            all styles
#   bash concepts/styles.sh hudpl      one style (names in the list at the end)
# The data stays real (model, effort, repo, branch, ctx / 5h / 7d); a theme
# only changes the drawing. Colors keep their meaning: model and effort colors
# from the lib, context by tokens, 5h / 7d by pace.
# Icons come from Nerd Font symbols (built into Ghostty).
source "$(cd "$(dirname "$0")/.." && pwd)/statusline-lib.sh"

# Glyphs (bash 3.2 has no \u).
read -r PL_R PL_SLANT CAP_L CAP_R I_BRANCH I_DIR I_MODEL I_CTX I_5H I_7D I_SHELL I_AGENT \
        I_HOME I_VOLCANO I_EYE I_BREAD I_RING I_TORII I_FUJI I_TRAIN I_WAVES I_MUSIC I_SUN < <(perl -CO -e '
  print join(" ", map { chr } 0xE0B0, 0xE0BC, 0xE0B6, 0xE0B4, 0xE0A0, 0xF07B, 0xF06A9, 0xF035B, 0xF051F,
    0xF00ED, 0xF018D, 0xF167A, 0xF02DE, 0xF1A83, 0xF0208, 0xF0CEE, 0xF07EB, 0xEEE6, 0xF02F5, 0xF052C,
    0xF078D, 0xF075A, 0xF059A), "\n"')

bg() { printf '\033[48;2;%s;%s;%sm' "$1" "$2" "$3"; }
B=$'\033[1m'
TRACK="52 56 68"; MARK="150 156 175"; DIM_G="95 100 115"; CREAM="236 228 210"; BRANCH_C="140 175 190"
lvl_rgb() { local v="P_$1"; printf '%s' "${!v}"; }
n_of() { echo $(( ($1 * $2 + 50) / 100 )); }   # pct width -> filled cells
rep() { local i s=""; for ((i = 0; i < $2; i++)); do s+="$1"; done; printf '%s' "$s"; }
hm() { local m=$1; printf '%d:%02d' $((m / 60)) $((m % 60)); }

# pace_lvl used elapsed% -> GREEN|YELLOW|ORANGE|RED (same rule as pace_pct)
pace_lvl() {
  awk -v u="$1" -v e="$2" 'BEGIN { e = e / 100; if (e < 0.05) e = 0.05
    p = (u / 100) / e
    print (u >= 90 || p > 1.5) ? "RED" : (p > 1.25) ? "ORANGE" : (p > 1) ? "YELLOW" : "GREEN" }'
}
effort_rgb() {
  case "$1" in low) echo "255 193 7";; medium) echo "78 186 101";; high) echo "177 185 249";;
    xhigh) echo "175 135 255";; max) echo "$P_RED";; *) echo "$P_GREY";; esac
}
model_rgb() {
  case "$(echo "$1" | tr '[:upper:]' '[:lower:]')" in
    *fable*) echo "$P_VIOLET";; *opus*) echo "215 119 87";; *sonnet*) echo "$P_BLUE";;
    *haiku*) echo "$P_GREEN";; *) echo "$P_GREY";; esac
}
lighter() { read -r r g b <<< "$1"; echo "$(( (r + 255) / 2 )) $(( (g + 255) / 2 )) $(( (b + 255) / 2 ))"; }
num() { printf '%s%s%s' "$(rgb $(lvl_rgb $1))" "$2" "$R"; }   # level text

# ---------------------------------------------------------------- bars
# blocks pct width: ▰▱ bar whose filled cells run a green→red gradient
blocks() {
  local w=$2 i out="" n=$(n_of $1 $2)
  for ((i = 0; i < w; i++)); do
    if (( i < n )); then
      local f=$(( i * 100 / (w - 1) )) c
      if   (( f < 45 )); then c=$P_GREEN
      elif (( f < 65 )); then c=$P_YELLOW
      elif (( f < 85 )); then c=$P_ORANGE
      else c=$P_RED; fi
      out+="$(rgb $c)▰"
    else out+="$(rgb $TRACK)▱"; fi
  done
  printf '%s%s' "$out" "$R"
}
# vu pct [cells]: equalizer bars climbing ▁→█, green→red
vu() {
  local w=${2:-8} n=$(n_of $1 ${2:-8}) i out="" h=("▁" "▂" "▃" "▄" "▅" "▆" "▇" "█")
  local cols=("$P_GREEN" "$P_GREEN" "$P_GREEN" "$P_YELLOW" "$P_YELLOW" "$P_ORANGE" "$P_ORANGE" "$P_RED")
  for ((i = 0; i < w; i++)); do
    local k=$(( i * 8 / w ))
    (( i < n )) && out+="$(rgb ${cols[$k]})${h[$k]}" || out+="$(rgb $TRACK)${h[$k]}"
  done
  printf '%s%s' "$out" "$R"
}
phase() { local p=$1; if [ $p -lt 13 ]; then echo ○; elif [ $p -lt 38 ]; then echo ◔; elif [ $p -lt 63 ]; then echo ◑; elif [ $p -lt 88 ]; then echo ◕; else echo ●; fi; }
spheres() {  # pct "gem rgb" [count]: lit while there is light left
  local k=${3:-5} lit=$(( ${3:-5} - $(n_of $1 ${3:-5}) ))
  printf '%s%s%s%s' "$B$(rgb $2)" "$(rep ◆ $lit)" "$R$(rgb 70 72 82)$(rep ◇ $((k - lit)))" "$R"
}
saber() {  # pct level [length]: the blade is what is left
  local L=${3:-10} left=$(( ${3:-10} - $(n_of $1 ${3:-10}) )) c=$(lvl_rgb $2)
  printf '%s▕▆▆▏%s%s%s%s' "$(rgb 150 150 160)" "$B$(rgb $(lighter "$c"))" "$(rep ━ $left)" "$(rgb $c)╸" "$R$(rgb 45 45 55)$(rep ┄ $((L - left)))$R"
}
dunes() {  # pct width: spice fills the dunes
  local n=$(n_of $1 $2) i out="" d=("░" "▒" "▓")
  for ((i = 0; i < $2; i++)); do
    (( i < n )) && out+="$(rgb 230 140 50)█" || out+="$(rgb 110 85 60)${d[$(( (i * 7) % 3 ))]}"
  done
  printf '%s%s' "$out" "$R"
}

# ---------------------------------------------------------------- the data
# model effort dir branch dirty ctx_tokens 5h_used 5h_elapsed% 7d_used 7d_elapsed% 5h_left
set_state() {
  M=$1 E=$2 DIR=$3 BR=$4 DIRTY=$5 CTX=$6 U5=$7 E5=$8 U7=$9 E7=${10} LEFT=${11}
  CTXL=$(ctx_level "$CTX" 1000000); CTXP=$(( CTX / 6000 ))  # bars are full at 600k, the red line
  [ $CTXP -gt 100 ] && CTXP=100
  L5=$(pace_lvl "$U5" "$E5"); L7=$(pace_lvl "$U7" "$E7")
  MC=$(model_rgb "$M"); EC=$(effort_rgb "$E")
  DOT=""; [ "$DIRTY" = 1 ] && DOT=" ●"
}

# powerline segs "bg|fg|text"... [separator]: segments joined by arrows
powerline() {
  local sep=$PL_R out="" prev="" s b f t
  for s in "$@"; do
    IFS='|' read -r b f t <<< "$s"
    [ -n "$prev" ] && out+="$(bg $b)$(rgb $prev)$sep"
    out+="$(bg $b)$(rgb $f)$t$R"; prev=$b
  done
  printf '%s%s%s%s' "$out" "$(rgb $prev)" "$sep" "$R"
}
pl_identity() {  # model, effort, folder, branch as powerline segments
  powerline "$MC|26 27 38|$B $I_MODEL $M " "44 46 62|$EC| $E " \
    "58 64 88|192 202 245| $I_DIR $DIR " "44 50 70|$BRANCH_C| $I_BRANCH $BR$DOT "
}

# ---------------------------------------------------------------- 1 Powerline
style_powerline() {
  local d="36 40 56"
  printf '%s' "$(powerline "$MC|26 27 38|$B $M " "44 46 62|$EC| $E " "58 64 88|192 202 245| $I_DIR $DIR " \
    "44 50 70|$BRANCH_C| $I_BRANCH $BR$DOT " "36 40 56|$(lvl_rgb $CTXL)| $I_CTX ctx $(fmt_k $CTX) " \
    "30 32 46|$(lvl_rgb $L5)| $I_5H 5h $U5% " "24 26 38|$(lvl_rgb $L7)| $I_7D 7d $U7% ")"
}

# ---------------------------------------------------------------- 2 Pills
pill() {  # accent "r g b", icon, text
  local a=$1 surf="40 42 56" dark="24 25 34"
  printf '%s%s%s %s %s %s %s%s%s' "$(rgb $a)" "$CAP_L" "$(bg $a)$(rgb $dark)" "$2" "$(bg $surf)$(rgb $a)" "$3" "$R$(rgb $surf)" "$CAP_R" "$R"
}
style_pills() {
  pill "$MC" "$I_MODEL" "$B$M$R$(bg 40 42 56) $(rgb $EC)$E"; printf ' '
  pill "$BRANCH_C" "$I_BRANCH" "$DIR $(rgb 105 110 125)/$(rgb $BRANCH_C) $BR$DOT"; printf ' '
  pill "$(lvl_rgb $CTXL)" "$I_CTX" "ctx $(fmt_k $CTX)"; printf ' '
  pill "$(lvl_rgb $L5)" "$I_5H" "5h $U5%"; printf ' '
  pill "$(lvl_rgb $L7)" "$I_7D" "7d $U7%"
}

# ---------------------------------------------------------------- 3 HUD
hud_gauges() {  # prefix: the ctx / 5h / 7d line shared by the two HUDs
  local G=$(rgb 90 95 110)
  printf '%s ctx %s %s  %s│%s  5h %s %s %s↻ %s%s  %s│%s  7d %s %s' "$1" \
    "$(blocks $CTXP 10)" "$(num $CTXL $(fmt_k $CTX))" "$G" "$R" \
    "$(blocks $U5 10)" "$(num $L5 $U5%)" "$G" "$LEFT" "$R" "$G" "$R" \
    "$(blocks $U7 10)" "$(num $L7 $U7%)"
}
style_hud() {
  local G=$(rgb 90 95 110)
  printf '%s╭─%s %s %s⟨%s%s%s⟩%s  %s%s%s %s  %s%s %s%s\n' "$G" "$R" \
    "$(rgb $MC)$B$M$R" "$G" "$(rgb $EC)" "$E" "$G" "$R" \
    "$G" "$I_DIR" "$R" "$(rgb 205 210 225)$DIR$R" "$G" "$I_BRANCH" "$(rgb $BRANCH_C)$BR" "$(rgb $P_YELLOW)$DOT$R"
  hud_gauges "${G}╰─$R"
}

# ---------------------------------------------------------------- 4 HUD Powerline
# The HUD with its first line as powerline segments.
style_hudpl() {
  pl_identity; echo
  hud_gauges " $(rgb 70 74 90)╰$R"
}

# ---------------------------------------------------------------- 5 Tokio
# Japanese palette: a torii seal, slanted brush separators, indigo and
# vermilion. Context is a wave, 5h is cherry blossom left on the branch,
# 7d is the Shinkansen from Tokyo to Kyoto, passing Fuji.
style_tokio() {
  local verm="196 62 46" ai="38 48 92" sumi="36 34 42" sakura="244 170 190" gold="220 190 120"
  local G=$(rgb 120 115 130)
  PL_R=$PL_SLANT powerline "$verm|$CREAM| $I_TORII " "$MC|26 22 20|$B $M " "$ai|$EC| $E " \
    "$sumi|$CREAM| $I_DIR $DIR " "28 26 32|$sakura| $I_BRANCH $BR$DOT "
  echo
  # line 2
  local W=10 n=$(n_of $CTXP 10) i wave="" h=("▂" "▃" "▅" "▆" "▅" "▃" "▂" "▃" "▅" "▆")
  for ((i = 0; i < W; i++)); do
    (( i < n )) && wave+="$(rgb $(lvl_rgb $CTXL))${h[$i]}" || wave+="$(rgb 50 60 95)${h[$i]}"
  done
  local petals=$(( 5 - $(n_of $U5 5) ))
  local bloom="$(rgb $sakura)$(rep ✿ $petals)$(rgb 85 70 80)$(rep ❀ $((5 - petals)))$R"
  local T=16 p=$(n_of $U7 15) trip="" fuji=5
  for ((i = 0; i < T; i++)); do
    if (( i == p )); then trip+="$B$(rgb 240 240 240)$I_TRAIN$R"
    elif (( i == fuji )); then trip+="$(rgb 170 190 230)$I_FUJI$R"
    elif (( i < p )); then trip+="$(rgb $(lvl_rgb $L7))━"
    else trip+="$(rgb 70 70 85)─"; fi
  done
  printf ' %s╰%s %s ctx %s %s   %s5h %s %s %s↻ %s%s   %s7d %s東京 %s %s京都%s %s' \
    "$G" "$R" "$(rgb 110 140 210)$I_WAVES$R" "$wave$R" "$(num $CTXL $(fmt_k $CTX))" \
    "$R" "$bloom" "$(num $L5 $U5%)" "$G" "$LEFT" "$R" \
    "$R" "$(rgb $gold)" "$trip$R" "$(rgb $gold)" "$R" "$(num $L7 $U7%)"
}

# ---------------------------------------------------------------- 6 Now Playing
# A 4x4 pixel cover tinted by the model and effort; the branch is the song,
# the repo the artist, the 5h window the track, ctx and 7d as levels.
style_nowplaying() {
  read -r r g b <<< "$MC"
  local px=("$MC" "$(lighter "$MC")" "$(( r / 3 )) $(( g / 3 )) $(( b / 3 ))" "$EC")
  local grid=(2 0 1 2  0 3 0 2  2 0 0 1  1 2 3 0) row0="" row1="" c
  for c in 0 1 2 3; do row0+="$(rgb ${px[${grid[$c]}]})$(bg ${px[${grid[$((4 + c))]}]})▀"; done; row0+=$R
  for c in 0 1 2 3; do row1+="$(rgb ${px[${grid[$((8 + c))]}]})$(bg ${px[${grid[$((12 + c))]}]})▀"; done; row1+=$R
  local W=26 pos=$(n_of $U5 26) G=$(rgb $DIM_G)
  printf '%s  %s%s%s%s %s· %s%s   %s%s%s %s%s%s\n' "$row0" "$B$(rgb $CREAM)" "$BR" "$(rgb $P_YELLOW)$DOT" "$R" "$G" "$DIR" "$R" \
    "$(rgb $MC)" "$M" "$R" "$(rgb $EC)" "$E" "$R"
  printf '%s  %s%s%s %s5h %s %s%s%s●%s%s %s5:00%s %s   %sctx%s %s %s  %s7d%s %s %s' "$row1" "$(rgb $MC)" "▶" "$R" \
    "$G" "$(hm $(( 300 * E5 / 100 )))" "$(rgb $(lvl_rgb $L5))" "$(rep ━ $pos)" "$(rgb 240 240 240)" "$R" "$(rgb $TRACK)$(rep ─ $((W - pos)))" \
    "$G" "$R" "$(num $L5 $U5%)" \
    "$G" "$R" "$(vu $CTXP 5)" "$(num $CTXL $(fmt_k $CTX))" "$G" "$R" "$(vu $U7 5)" "$(num $L7 $U7%)"
}

# ---------------------------------------------------------------- 7 VU meter
style_vu() {
  local G=$(rgb $DIM_G)
  printf '%s %s %s%s  %s%s %s%s%s' "$(rgb $MC)$I_MUSIC$R" "$B$(rgb $MC)$M$R" "$(rgb $EC)" "$E$R" \
    "$G" "$I_BRANCH" "$R$BR" "$(rgb $P_YELLOW)$DOT" "$R"
  printf '   %sctx%s %s %s   %s5h%s %s %s   %s7d%s %s %s' \
    "$G" "$R" "$(vu $CTXP)" "$(num $CTXL $(fmt_k $CTX))" \
    "$G" "$R" "$(vu $U5)" "$(num $L5 $U5%)" \
    "$G" "$R" "$(vu $U7)" "$(num $L7 $U7%)"
}

# ---------------------------------------------------------------- 8 Dos lunas (1Q84)
# The 5h window is the yellow moon, the 7d window the small green one, as
# phases; the model is a hanko seal.
style_lunas() {
  local ink=$(rgb 120 118 130) n=$(n_of $CTXP 6)
  local beads="$(rgb $(lvl_rgb $CTXL))$(rep ● $n)$(rgb $TRACK)$(rep ○ $((6 - n)))$R"
  printf '%s %s %s %s%s%s  %s%s %s%s%s  %sctx%s %s %s  %s5h%s %s %s  %s7d%s %s %s' \
    "$(bg $MC)$(rgb 30 22 20)$B" "$M" "$R" "$(rgb $EC)" "$E" "$R" \
    "$ink" "$I_BRANCH" "$(rgb $CREAM)$BR" "$(rgb $P_YELLOW)$DOT" "$R" \
    "$ink" "$R" "$beads" "$(num $CTXL $(fmt_k $CTX))" \
    "$ink" "$R" "$(rgb 245 215 120)$(phase $U5)$R" "$(num $L5 $U5%)" \
    "$ink" "$R" "$(rgb 140 200 140)$(phase $U7)$R" "$(num $L7 $U7%)"
}

# ---------------------------------------------------------------- 9 Esferas (Cosmere)
# Spheres stay lit while Stormlight remains and go dun as it is spent:
# diamond for ctx, sapphire for 5h, emerald for 7d.
style_esferas() {
  local G=$(rgb $DIM_G)
  printf '%s⟡ %s%s %s%s%s  %s%s %s%s%s' "$(rgb $MC)$B" "$M" "$R" "$(rgb $EC)" "$E" "$R" \
    "$G" "$I_BRANCH" "$R$BR" "$(rgb $P_YELLOW)$DOT" "$R"
  printf '   %sctx%s %s %s   %s5h%s %s %s %s↻ %s%s   %s7d%s %s %s' \
    "$G" "$R" "$(spheres $CTXP "225 235 255")" "$(num $CTXL $(fmt_k $CTX))" \
    "$G" "$R" "$(spheres $U5 "90 140 255")" "$(num $L5 $U5%)" "$G" "$LEFT" "$R" \
    "$G" "$R" "$(spheres $U7 "70 205 130")" "$(num $L7 $U7%)"
}

# ---------------------------------------------------------------- 10 Arrakis (Dune)
# Desert palette: spice fills the dunes for ctx, water drops for 5h,
# the sandworm closes in on the camp for 7d.
style_arrakis() {
  local sand=$(rgb 196 160 110) dust=$(rgb 110 85 60) G=$(rgb 150 120 85)
  local drops=$(( 5 - $(n_of $U5 5) )) wpos=$(n_of $U7 10)
  local water="$(rgb 120 180 230)$(rep ● $drops)${dust}$(rep ○ $((5 - drops)))$R"
  local worm="${dust}$(rep · $((10 - wpos)))$(rgb $(lvl_rgb $L7))$(rep ≋ $wpos)◖$R${sand}⌂$R"
  printf '%s %s%s %s%s%s   %s%s %s%s%s   %sctx%s %s %s   %s5h%s %s %s   %s7d%s %s %s' \
    "$(rgb 230 150 60)$I_SUN$R" "$(rgb $MC)$B" "$M$R" "$(rgb $EC)" "$E" "$R" \
    "$G" "$I_BRANCH" "$R${sand}$BR" "$(rgb $P_YELLOW)$DOT" "$R" \
    "$G" "$R" "$(dunes $CTXP 8)" "$(num $CTXL $(fmt_k $CTX))" \
    "$G" "$R" "$water" "$(num $L5 $U5%)" \
    "$G" "$R" "$worm" "$(num $L7 $U7%)"
}

# ---------------------------------------------------------------- 11 Sables (Star Wars)
# Each gauge is a lightsaber: the blade is what is left, Jedi green to Sith red.
style_sables() {
  local G=$(rgb $DIM_G)
  printf '%s%s%s %s%s%s  %s%s %s%s%s' "$B$(rgb $MC)" "$M" "$R" "$(rgb $EC)" "$E" "$R" "$G" "$I_BRANCH" "$R$BR" "$(rgb $P_YELLOW)$DOT" "$R"
  printf '   %sctx%s %s %s   %s5h%s %s %s   %s7d%s %s %s' \
    "$G" "$R" "$(saber $CTXP $CTXL)" "$(num $CTXL $(fmt_k $CTX))" \
    "$G" "$R" "$(saber $U5 $L5)" "$(num $L5 $U5%)" \
    "$G" "$R" "$(saber $U7 $L7)" "$(num $L7 $U7%)"
}

# ---------------------------------------------------------------- 12 Tierra Media (LOTR)
# 7d is the road from the Shire (home) to Mordor (volcano and the Eye), the
# hobbit walking it; 5h is lembas left; ctx is the weight of the Ring.
style_tierra() {
  local G=$(rgb $DIM_G) gold=$(rgb 220 185 90)
  local W=20 p=$(n_of $U7 19) i road=""
  for ((i = 0; i < W; i++)); do
    if (( i == p )); then road+="$B$(rgb 240 240 240)●$R"
    elif (( i == 6 || i == 11 || i == 15 )); then road+="${gold}◇$R"
    elif (( i < p )); then road+="$(rgb $(lvl_rgb $L7))━$R"
    else road+="$(rgb 70 72 82)─$R"; fi
  done
  local lembas=$(( 4 - $(n_of $U5 4) ))
  printf '%s%s%s %s%s%s  %s%s %s%s%s   %s7d %s%s %s %s%s%s %s' \
    "$B$(rgb $MC)" "$M" "$R" "$(rgb $EC)" "$E" "$R" "$G" "$I_BRANCH" "$R$BR" "$(rgb $P_YELLOW)$DOT" "$R" \
    "$G" "$(rgb 120 170 90)" "$I_HOME" "$road" "$(rgb 200 70 40)$I_VOLCANO" "$(rgb 255 120 40)$B$I_EYE" "$R" "$(num $L7 $U7%)"
  printf '   %s5h %s%s%s %s   %sctx %s%s%s %s' \
    "$G" "$(rgb 215 185 130)$(rep "$I_BREAD " $lembas)" "$(rgb 70 72 82)$(rep "$I_BREAD " $((4 - lembas)))" "$R" "$(num $L5 $U5%)" \
    "$G" "$gold" "$I_RING" "$R" "$(num $CTXL $(fmt_k $CTX))"
}

# ---------------------------------------------------------------- subagents and shells
# Rows under the bar: grey so several stay quiet; color only for an Opus
# model, effort high or above, and ctx of 300k+. Each style lends its gauge.
mini() {  # style pct level: a five-cell ctx gauge in the style's own drawing
  case $1 in
    vu|nowplaying) vu $2 5 ;;
    sables)  saber $2 $3 5 ;;
    esferas) spheres $2 "225 235 255" 3 ;;
    lunas)   printf '%s%s%s' "$(rgb $(lvl_rgb $3))" "$(phase $2)" "$R" ;;
    arrakis) dunes $2 5 ;;
    tierra)  printf '%s%s%s' "$(rgb $(lvl_rgb $3))" "$I_RING" "$R" ;;
    *)       blocks $2 5 ;;
  esac
}
SUBS=(
  "implementer|Sonnet 5.5|medium|Build the export|84000|95|56900"
  "reviewer|Opus 5.5|xhigh|Review the change|41000|52|12400"
  "Explore|Haiku 5.5|low|Find the callers|352000|12|800"
)
SHELLS="test_server.sh 4m 12s|vite 18m 03s"
subrow() {  # style last? type model effort label ctx secs tokens
  local st=$1 last=$2 type=$3 model=$4 eff=$5 label=$6 ctx=$7 secs=$8 tok=$9
  local G=$(rgb $DIM_G) m e c lead
  case $model in Opus*) m="$(rgb $(model_rgb "$model"))$model$R$G" ;; *) m="$model" ;; esac
  case $eff in high|xhigh|max) e="$(rgb $(effort_rgb $eff))$eff$R$G" ;; *) e="$eff" ;; esac
  local cp=$(( ctx / 6000 )) cl; [ $cp -gt 100 ] && cp=100; cl=$(ctx_level $ctx 1000000)
  [ $ctx -ge 300000 ] && c="$(rgb $P_RED)$(fmt_k $ctx)$R$G" || c="$(fmt_k $ctx)"
  case $st in
    powerline|hudpl) lead="$(bg 40 42 56)$G $I_AGENT $type $R$(rgb 40 42 56)$PL_R$R$G" ;;
    tokio)           lead="$(bg 36 34 42)$G $I_AGENT $type $R$(rgb 36 34 42)$PL_SLANT$R$G" ;;
    pills)           lead="$(rgb 60 62 76)$CAP_L$(bg 60 62 76)$(rgb 170 175 190)$I_AGENT $type$R$(rgb 60 62 76)$CAP_R$R$G" ;;
    *)               [ "$last" = 1 ] && lead="${G}└─ $type" || lead="${G}├─ $type" ;;
  esac
  printf '%s %s · %s  %s   ctx %s %s  %ss  ↓ %s%s' "$lead" "$m" "$e" "$label" "$(mini $st $cp $cl)$G" "$c" \
    "$( [ $secs -ge 60 ] && echo "$((secs / 60))m $((secs % 60))" || echo "$secs")" "$(fmt_k $tok)" "$R"
}
shellrow() {  # style: background shells Claude started, from the child processes of claude
  local G=$(rgb $DIM_G) items="" s
  IFS='|' read -ra list <<< "$SHELLS"
  for s in "${list[@]}"; do items+="${items:+ · }$s"; done
  case $1 in
    powerline|hudpl) printf '%s%s %s %d shells %s%s%s %s%s' "$(bg 40 42 56)" "$G" "$I_SHELL" ${#list[@]} "$R$(rgb 40 42 56)" "$PL_R" "$R" "$G$items" "$R" ;;
    tokio) printf '%s%s %s %d shells %s%s%s %s%s' "$(bg 36 34 42)" "$G" "$I_SHELL" ${#list[@]} "$R$(rgb 36 34 42)" "$PL_SLANT" "$R" "$G$items" "$R" ;;
    pills) printf '%s%s%s%s %d shells%s%s%s %s%s' "$(rgb 60 62 76)" "$CAP_L" "$(bg 60 62 76)$(rgb 170 175 190)" "$I_SHELL" ${#list[@]} "$R$(rgb 60 62 76)" "$CAP_R" "$R" "$G$items" "$R" ;;
    *) printf '%s%s %d shells  %s%s' "$G" "$I_SHELL" ${#list[@]} "$items" "$R" ;;
  esac
}
subagents() {  # style
  local i n=${#SUBS[@]}
  for ((i = 0; i < n; i++)); do
    IFS='|' read -r t m e l c s k <<< "${SUBS[$i]}"
    printf '\n  %s' "$(subrow $1 $(( i == n - 1 )) "$t" "$m" "$e" "$l" "$c" "$s" "$k")"
  done
  printf '\n  %s' "$(shellrow $1)"
}

# ---------------------------------------------------------------- show
STATES=(
  "Opus 5.5|medium|AiDataTransform|dev|0|84000|18|40|22|45|3h"
  "Sonnet 5.5|high|AiDataTransform|task/export-csv|1|340000|55|50|48|43|2h 30m"
  "Fable 5.2|max|claude-statusline|main|1|520000|88|60|81|60|1h 10m"
)
H=$'\033[1m'
show() {  # style title
  echo; echo "$H$2$R"; echo
  local n=0
  for st in "${STATES[@]}"; do
    n=$((n + 1))
    IFS='|' read -r a b c d e f g h i j k <<< "$st"
    set_state "$a" "$b" "$c" "$d" "$e" "$f" "$g" "$h" "$i" "$j" "$k"
    printf '  '
    "style_$1" | { IFS= read -r l; printf '%s' "$l"; while IFS= read -r l || [ -n "$l" ]; do printf '\n  %s' "$l"; done; }
    [ $n = 2 ] && subagents "$1"
    echo; echo
  done
}
only=${1:-}
run() { if [ -z "$only" ] || [ "$only" = "$1" ]; then show "$@"; fi; }
run powerline  " 1 · powerline — bloques con flechas"
run pills      " 2 · pills — cápsulas de dos tonos, tipo badge"
run hud        " 3 · hud — dos líneas, medidores con degradado"
run hudpl      " 4 · hudpl — el HUD con la primera línea en Powerline"
run tokio      " 5 · tokio — sello torii, pinceladas, ola de contexto, sakura en 5h, Shinkansen Tokio→Kioto pasando el Fuji en 7d"
run nowplaying " 6 · nowplaying — portada pixel del modelo; la rama es la canción y 5h la pista"
run vu         " 7 · vu — ecualizador ▁→█ de verde a rojo"
run lunas      " 8 · lunas (1Q84) — 5h la luna amarilla, 7d la pequeña verde; el modelo es un sello"
run esferas    " 9 · esferas (Cosmere) — esferas que se apagan al gastarse"
run arrakis    "10 · arrakis (Dune) — especia, agua y el gusano que se acerca"
run sables     "11 · sables (Star Wars) — la hoja es lo que te queda, verde Jedi a rojo Sith"
run tierra     "12 · tierra (LOTR) — de la Comarca a Mordor y el Ojo; lembas en 5h; el Anillo pesa el contexto"
echo
