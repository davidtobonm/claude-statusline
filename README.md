# claude-statusline

My Claude Code status line, the same on every account and machine, in a Tokio style.

![The bar calm, mid and hot, and the subagent rows](screenshot.svg)

Regenerate it with `uv run --with fonttools make-screenshot.py`. Icons are Nerd Font symbols: built into Ghostty; other terminals need a Nerd Font.

- **Line 1**, on segments joined by slanted brush strokes: a torii seal, the **model** in its own color (Opus Anthropic orange, Sonnet blue, Haiku green, Fable violet), the **effort** in the `/effort` picker's colors (low yellow, medium green, high lavender, xhigh purple, max red), the folder, and the branch with `●` when tracked files changed.
- **Line 2**: **ctx** as a bowl of ramen noodles; **5h** as cherry blossom left on the branch and the time to its reset; **7d** as the Shinkansen from 東京 to 京都, past Fuji. Each window shows only when the account reports it.
- **Context** is judged by tokens, since models lose quality long before a 1M window fills: green under 300k, yellow under 450k, orange under 600k, red from there (the noodles are full at 600k). A small window also turns by share (50 / 70 / 85 %); the worse of the two wins.
- **5h / 7d** are colored by pace: used % against the share of the window already gone. At or under pace green, up to 1.25× yellow, up to 1.5× orange, above that (or 90 %+) red. 30 % on day 1 is red, 30 % on day 5 is green.
- **Subagent rows** (`subagentStatusLine`), compact so the numbers stay in view: type, model, effort, context (read from the subagent's transcript), time, tokens, then the task cut at 32 characters. Grey, so several rows stay quiet; color only for an Opus model, effort high or above, and context of 300k+ in red.

## Install

```bash
git clone https://github.com/davidtobonm/claude-statusline.git ~/Documents/claude-statusline
bash ~/Documents/claude-statusline/install.sh
```

The installer points `statusLine` and `subagentStatusLine` in `~/.claude/settings.json` (or `$CLAUDE_CONFIG_DIR`) straight at this folder, keeping the rest and leaving a backup. It also adds a SessionStart hook that runs `sync.sh` in the background: each new session pulls what other machines pushed and commits and pushes what changed here. So edit the scripts in this folder, on any machine or account, and the others get it on their next session. Needs `bash`, `jq` and `perl`; on Windows, run it in Git Bash.

The config lives in `~/.claude`, not in the account, so every account logged in on the same machine shares it.

## Files

| File | What it does |
|---|---|
| `statusline-command.sh` | the main bar |
| `subagent-statusline.sh` | the row of each running subagent |
| `statusline-lib.sh` | colors and helpers both share |
| `statusline-preview.sh` | prints the bar calm, mid and hot, and subagent rows, through the real scripts |
| `install.sh` | sets up Claude Code on this machine |
| `sync.sh` | pull, commit, push (the SessionStart hook runs it; `sync.log` says what it did) |
| `make-screenshot.py` | renders the preview as `screenshot.svg`, backgrounds and icons included |
| `concepts/styles.sh` | nine style concepts (powerline, pills, HUD, HUD powerline, Tokio, now playing, VU, Cosmere spheres, Middle-earth) over the same real data, with subagent and shell rows; `bash concepts/styles.sh <name>` shows one |

`subagentStatusLine` is marked deprecated in favor of mods in Claude Code; when it stops working, the subagent rows move to a mod.
