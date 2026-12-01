#!/bin/bash
# Preview the status line without /model or /effort:
#   bash statusline-preview.sh  (from this folder)
# Renders through the real scripts, so it shows exactly what the bar shows.
SL="$(dirname "$0")/statusline-command.sh"
SUB="$(dirname "$0")/subagent-statusline.sh"
now=$(date +%s)
H=$'\033[1m'; R=$'\033[0m'

bar() {  # model effort ctx(10k) 5h_used 5h_elapsed_min 7d_used 7d_elapsed_days
  jq -n --arg m "$1" --arg e "$2" --argjson c "$(( $3 * 10000 ))" \
        --argjson f "$4" --argjson fr "$(( now + 18000 - $5 * 60 ))" \
        --argjson w "$6" --argjson wr "$(( now + 604800 - $7 * 86400 ))" --arg d "$PWD" \
    '{model:{display_name:$m}, effort:{level:$e}, workspace:{current_dir:$d},
      context_window:{context_window_size:1000000, current_usage:{input_tokens:$c}},
      rate_limits:{five_hour:{used_percentage:$f, resets_at:$fr},
                   seven_day:{used_percentage:$w, resets_at:$wr}}}' | bash "$SL" | sed '2,$s/^/  /'
  echo; echo
}

echo "${H}Calm, mid, hot${R}"; echo
printf '  '; bar "Opus 5.5" medium 8 15 90 18 3
printf '  '; bar "Sonnet 5.5" high 34 55 150 48 3
printf '  '; bar "Haiku 5.5" low 47 40 60 35 6
printf '  '; bar "Fable 5.2" max 58 88 200 81 5

echo "${H}Subagent rows${R}"
jq -n --argjson s $(( (now - 95) * 1000 )) '{tasks: [
  {id:"a", agentType:"implementer", label:"Build the export", startTime:$s, model:"claude-sonnet-5-5", effort:"medium", tokenCount:56900, contextTokens:84000},
  {id:"b", agentType:"reviewer", label:"Review the change", startTime:$s, model:"claude-opus-5-5", effort:"xhigh", tokenCount:12400, contextTokens:41000},
  {id:"c", agentType:"Explore", label:"Find the callers", startTime:$s, model:"claude-haiku-5-5", effort:"low", tokenCount:800, contextTokens:22000},
  {id:"e", agentType:"general-purpose", label:"Research the hard question", startTime:$s, model:"claude-fable-5-2", effort:"max", tokenCount:148000, contextTokens:352000}
]}' | bash "$SUB" | jq -r '"  " + .content'
