#!/bin/bash
# Subagent rows (setting subagentStatusLine): one JSON line per task,
# {"id", "content"}: type model (effort) · what it does · ctx % · time · tokens.
# Context used comes from the last API usage in the subagent's own transcript
# (<session>/subagents/agent-<id>.jsonl), against its contextWindowSize.
source "$(dirname "$0")/statusline-lib.sh"
input=$(cat)
now=$(date +%s)
subdir="$(dirname "$(printf '%s' "$input" | jq -r '.transcript_path // empty')")/$(printf '%s' "$input" | jq -r '.session_id // empty')/subagents"

ctx_of() {  # id window -> used percent, empty when unknown
  local log="$subdir/agent-$1.jsonl"
  [ -f "$log" ] && [ -n "$2" ] || return
  tail -c 400000 "$log" | jq -rR --argjson w "$2" 'fromjson? | select(.message.usage) | .message.usage
    | (.input_tokens + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)) * 100 / $w' \
    2>/dev/null | tail -1
}

printf '%s' "$input" | jq -r '.tasks[] | [.id, (.agentType // .type // "agent"), (.model // ""), (.effort // ""),
  ((.label // .description // "")[0:60]), (.startTime // ""), (.tokenCount // 0), (.contextWindowSize // "")] | map(tostring) | join("\u001f")' \
| while IFS=$'\x1f' read -r id type model effort label start tokens window; do
  name=$(model_name "$model"); [ -z "$name" ] && name="?"
  ctx=$(ctx_of "$id" "$window")
  meta=""
  [ -n "$ctx" ] && meta=" ${DIM}·${R} $(pct ctx "$ctx")$DIM"
  if [ -n "$start" ]; then
    s=$(( now - start / 1000 ))
    [ $s -lt 60 ] && meta="$meta · ${s}s" || meta="$meta · $((s / 60))m $((s % 60))s"
  fi
  if [ "$tokens" -ge 1000 ]; then tk="$((tokens / 1000)).$(( tokens % 1000 / 100 ))k"; else tk=$tokens; fi
  content="$type $(model_effort "$name" "$effort")$DIM · $R$label$DIM$meta · ↓ $tk tokens$R"
  jq -cn --arg id "$id" --arg content "$content" '{id: $id, content: $content}'
done
