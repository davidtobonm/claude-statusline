#!/bin/bash
# Preview every status line color without /model or /effort:
#   bash statusline-preview.sh  (from this folder)
# Renders through the real scripts, so it shows exactly what the bar shows.
SL="$(dirname "$0")/statusline-command.sh"
SUB="$(dirname "$0")/subagent-statusline.sh"
now=$(date +%s)
H=$'\033[1m'; R=$'\033[0m'

bar() {  # model effort ctx week week_elapsed_days
  local reset=$(( now + (7 * 86400) - ${5:-3} * 86400 ))
  jq -n --arg m "$1" --arg e "$2" --argjson c "$(( ${3:-20} * 10000 ))" --argjson w "${4:-20}" \
        --argjson r "$reset" --arg d "$PWD" \
    '{model:{display_name:$m}, effort:{level:$e}, workspace:{current_dir:$d},
      context_window:{context_window_size:1000000, current_usage:{input_tokens:$c}},
      rate_limits:{seven_day:{used_percentage:$w, resets_at:$r}}}' | bash "$SL"
  echo
}

echo "${H}Modelos × esfuerzos${R}"
for m in "Opus 5.5" "Sonnet 5.5" "Haiku 5.5" "Fable 5.2"; do
  for e in low medium high xhigh max; do printf '  '; bar "$m" "$e"; done
  echo
done

echo "${H}Contexto por tokens (verde <300k · amarillo <450k · naranja <600k · rojo)${R}"
for c in 9 35 50 70; do printf '  '; bar "Opus 5.5" medium "$c" 10; done
echo

echo "${H}Semana según el ritmo (día transcurrido / % usado)${R}"
for case in "1 10" "1 30" "1 60" "3 30" "3 50" "5 30" "5 60" "5 80" "6 95"; do
  set -- $case
  printf '  día %s, %2s%%  →  ' "$1" "$2"; bar "Opus 5.5" medium 20 "$2" "$1"
done
echo

echo "${H}Filas de subagentes${R}"
jq -n --argjson s $(( (now - 95) * 1000 )) '{tasks: [
  {id:"a", agentType:"implementer", label:"Build the export", startTime:$s, model:"claude-sonnet-5-5", effort:"medium", tokenCount:56900, contextTokens:84000},
  {id:"b", agentType:"reviewer", label:"Review the change", startTime:$s, model:"claude-opus-5-5", effort:"xhigh", tokenCount:12400, contextTokens:41000},
  {id:"c", agentType:"Explore", label:"Find the callers", startTime:$s, model:"claude-haiku-5-5", effort:"low", tokenCount:800, contextTokens:22000},
  {id:"d", agentType:"verifier", label:"Check the page in the browser", startTime:$s, model:"claude-sonnet-5-5", effort:"high", tokenCount:31200, contextTokens:120000},
  {id:"e", agentType:"general-purpose", label:"Research the hard question", startTime:$s, model:"claude-fable-5-2", effort:"max", tokenCount:148000, contextTokens:352000},
  {id:"f", agentType:"Plan", label:"Design the migration", startTime:$s, model:"claude-opus-5-5", effort:"high", tokenCount:22000, contextTokens:64000}
]}' | bash "$SUB" | jq -r '"  ◯ " + .content'
