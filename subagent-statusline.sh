#!/bin/bash
# Subagent rows (setting subagentStatusLine): one JSON line per task,
# {"id", "content"}, compact and in order of what needs a look first:
# type · model effort · ctx · time · tokens · what it does (cut at 32 characters).
# Grey by default, so several rows stay quiet. Only what needs a look gets
# color: an Opus model, effort high or above, and context of 300k+ (red).
# Context comes from the last API usage in the subagent's own transcript
# (<session>/subagents/agent-<id>.jsonl), or a task's contextTokens (the preview).
source "$(dirname "$0")/statusline-lib.sh"
input=$(cat)
now=$(date +%s)
subdir="$(dirname "$(printf '%s' "$input" | jq -r '.transcript_path // empty')")/$(printf '%s' "$input" | jq -r '.session_id // empty')/subagents"
G=$(rgb $P_GREY)

ctx_of() {  # id -> context tokens, empty when unknown
  local log="$subdir/agent-$1.jsonl"
  [ -f "$log" ] || return
  tail -c 400000 "$log" | jq -rR 'fromjson? | select(.message.usage) | .message.usage
    | .input_tokens + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)' \
    2>/dev/null | tail -1
}

printf '%s' "$input" | jq -r '.tasks[] | [.id, ((.agentType // .type // "agent") | sub("-purpose$"; "") | if length > 14 then .[0:13] + "…" else . end), (.model // ""), (.effort // ""),
  ((.label // .description // "") | if length > 32 then .[0:31] + "…" else . end), (.startTime // ""), (.tokenCount // 0), (.contextTokens // "")] | map(tostring) | join("\u001f")' \
| while IFS=$'\x1f' read -r id type model effort label start tokens given_ctx; do
  name=$(model_name "$model" | cut -d' ' -f1); [ -z "$name" ] && name="?"
  case "$name" in Opus*) m="$(model_color "$name")$name$R$G" ;; *) m="$name" ;; esac
  case "$effort" in
    high|xhigh|max) m="$m $(effort_text "$effort" "$effort")$G" ;;
    ?*) m="$m $effort" ;;
  esac
  ctx=${given_ctx:-$(ctx_of "$id")}
  meta=""
  if [ -n "$ctx" ]; then
    if [ "$ctx" -ge 300000 ]; then meta="$(rgb $P_RED)ctx $(fmt_k "$ctx")$R$G"
    else meta="ctx $(fmt_k "$ctx")"; fi
  fi
  if [ -n "$start" ]; then
    s=$(( now - start / 1000 ))
    [ $s -lt 60 ] && t="${s}s" || t="$((s / 60))m$((s % 60))s"
    meta="${meta:+$meta · }$t"
  fi
  content="$(bg $SUMI)$G $I_AGENT $type $R$(rgb $SUMI)$SLANT$R$G $m${meta:+ · $meta} · ↓$(fmt_k "$tokens") · $label$R"
  jq -cn --arg id "$id" --arg content "$content" '{id: $id, content: $content}'
done
