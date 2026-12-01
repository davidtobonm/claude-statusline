# claude-statusline

My Claude Code status line, the same on every account and machine. Two lines in the Tokio style: a torii seal, then model, effort, folder and branch on slanted segments; below, ctx as a bowl of ramen noodles, 5h as cherry blossom left and the time to its reset, 7d as the Shinkansen from Tokyo to Kyoto past Fuji. Icons are Nerd Font symbols (built into Ghostty). The screenshot below still shows the earlier one-line bar's colors.

![Every model, effort, context level, weekly pace and subagent row](screenshot.svg)

Regenerate it with `python3 make-screenshot.py`.

- **Model** in its own color: Opus in Anthropic orange, Sonnet blue, Haiku green, Fable violet.
- **Effort** in the `/effort` picker's colors: low yellow, medium green, high lavender, xhigh purple, max red.
- **Context** by tokens, since models lose quality long before a 1M window fills: green under 300k, yellow under 450k, orange under 600k, red from there. A small window also turns by share (50 / 70 / 85 %); the worse of the two wins.
- **5h / 7d usage** colored by pace: used % against the share of the window already gone. At or under pace green, up to 1.25× yellow, up to 1.5× orange, above that (or 90 %+) red. 30 % on day 1 is red, 30 % on day 5 is green. Each shows only when the account reports that window.
- **Subagent rows** (`subagentStatusLine`): type, model, effort, task, context (read from the subagent's transcript), time and tokens, all in grey so several rows stay quiet. Color shows only what needs a look: an Opus model, effort high or above, context of 300k+ in red.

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
| `statusline-preview.sh` | prints every model, effort, level and subagent example |
| `install.sh` | sets up Claude Code on this machine |
| `sync.sh` | pull, commit, push (the SessionStart hook runs it; `sync.log` says what it did) |
| `make-screenshot.py` | renders the preview as `screenshot.svg` |
| `concepts/styles.sh` | nine style concepts (powerline, pills, HUD, HUD powerline, Tokio, now playing, VU, Cosmere spheres, Middle-earth) over the same real data, with subagent and shell rows; `bash concepts/styles.sh <name>` shows one |

`subagentStatusLine` is marked deprecated in favor of mods in Claude Code; when it stops working, the subagent rows move to a mod.
