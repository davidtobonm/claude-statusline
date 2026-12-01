# claude-statusline

My Claude Code status line, the same on every account and machine.

```
Opus 5.5 (medium) · repo · branch · ctx 9% · 5h 41% · 7d 23%
◯ implementer Sonnet 5.5 (high) · Build the export · ctx 7% · 1m 36s · ↓ 56.9k tokens
```

- **Model** in its own color: Opus in Anthropic orange, Sonnet blue, Haiku green, Fable violet.
- **Effort** in the `/effort` picker's colors: low yellow, medium green, high lavender, xhigh purple, max red.
- **Context** as a traffic light: under 50 % green, under 70 yellow, under 85 orange, then red.
- **5h / 7d usage** colored by pace: used % against the share of the window already gone. At or under pace green, up to 1.25× yellow, up to 1.5× orange, above that (or 90 %+) red. 30 % on day 1 is red, 30 % on day 5 is green. Each shows only when the account reports that window.
- **Subagent rows** (`subagentStatusLine`): type, model, effort, task, context used (read from the subagent's transcript), time and tokens.

## Install

```bash
git clone https://github.com/davidtobonm/claude-statusline.git ~/Documents/claude-statusline
bash ~/Documents/claude-statusline/install.sh
```

The installer links the scripts into `~/.claude` (or `$CLAUDE_CONFIG_DIR`), so a `git pull` updates them, and sets `statusLine` and `subagentStatusLine` in `settings.json`, keeping the rest and leaving a backup. Needs `bash`, `jq` and `perl`; on Windows, run it in Git Bash.

The config lives in `~/.claude`, not in the account, so every account logged in on the same machine shares it.

## Files

| File | What it does |
|---|---|
| `statusline-command.sh` | the main bar |
| `subagent-statusline.sh` | the row of each running subagent |
| `statusline-lib.sh` | colors and helpers both share |
| `statusline-preview.sh` | prints every model, effort, level and subagent example |

`subagentStatusLine` is marked deprecated in favor of mods in Claude Code; when it stops working, the subagent rows move to a mod.
