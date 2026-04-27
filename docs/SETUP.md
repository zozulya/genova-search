# Setup Guide — Genova Property Search Agent

This guide walks through the complete setup from a fresh clone to a fully
running agent. Every command is tested against the actual directory layout
discovered during setup. Read the reasoning notes — they explain *why* each
step is structured the way it is, which will save you time when things change.

---

## Directory layout

Before starting, understand what lives where and why:

```
~/openclaw/genova-search/          ← your project root (git repo)
├── skills/                        ← SKILL.md files — tracked in git
├── data/                          ← runtime data — gitignored, local only
├── logs/                          ← agent logs — gitignored
├── outreach/                      ← drafted broker messages — gitignored
├── docs/                          ← this file and schema.sql
├── AGENTS.md                      ← project context appended to workspace
├── USER.md                        ← your search criteria and preferences
├── SOUL.md                        ← agent tone and behaviour rules
├── TOOLS.md                       ← tool hints for this project
└── MEMORY.md                      ← running notes: brokers, benchmarks, flags

~/.openclaw/workspace/             ← OpenClaw's live workspace root
├── skills/                        ← what OpenClaw actually reads at runtime
│   ├── genova-market-scout/
│   ├── listing-normalizer-it/
│   ├── broker-outreach-it/
│   ├── italy-due-diligence/
│   └── weekly-shortlist-review/
├── AGENTS.md                      ← default OpenClaw file — do NOT replace
├── USER.md                        ← default OpenClaw file — do NOT replace
└── ...                            ← other OpenClaw defaults
```

**Why two locations?**
OpenClaw reads skills from `~/.openclaw/workspace/skills/` at runtime.
Your project files live in `~/openclaw/genova-search/` where git can track them.
A post-commit hook (Step 3) keeps the two in sync automatically.

---

## Prerequisites

Install these before starting:

```bash
# Homebrew (macOS)
brew install sqlite3 jq

# Verify OpenClaw is running
openclaw health

# Verify OpenClaw version (tested on 2026.4.x)
openclaw --version
```

- OpenClaw installed and gateway running (`openclaw gateway --force` if not)
- Telegram bot token from @BotFather (needed for Step 4)
- macOS — for Windows/WSL2 replace `brew` with `apt` and adjust paths

---

## Step 1 — Clone or copy the project

If you are setting up from git:

```bash
git clone git@github.com:youruser/genova-search.git \
  ~/openclaw/genova-search
```

If you are copying from an existing location:

```bash
cp -r /path/to/genova-search ~/openclaw/genova-search
```

Verify the structure looks right:

```bash
ls ~/openclaw/genova-search/
# Expected: AGENTS.md  MEMORY.md  README.md  SOUL.md  TOOLS.md
#           USER.md  data  docs  logs  outreach  skills
```

---

## Step 2 — Sync skills to the OpenClaw workspace

OpenClaw reads skills from `~/.openclaw/workspace/skills/`.
Your skill source files are in `~/openclaw/genova-search/skills/`.
This step copies them across.

```bash
# Create the target directory if it does not exist
mkdir -p ~/.openclaw/workspace/skills/

# Copy all five skills
cp -r ~/openclaw/genova-search/skills/* \
  ~/.openclaw/workspace/skills/

# Verify all five are present
ls ~/.openclaw/workspace/skills/
# Expected: broker-outreach-it  genova-market-scout  italy-due-diligence
#           listing-normalizer-it  weekly-shortlist-review
```

**Why not use extraDirs or symlinks?**
`extraDirs` has the lowest discovery precedence and is unreliable across
gateway restarts (the gateway rewrites `openclaw.json` and strips manual edits).
Symlinks cause "too many levels" errors on macOS when the link target is outside
the workspace root. A real copy at the correct path is the most reliable approach.

---

## Step 3 — Install the git post-commit hook

This hook automatically syncs your skills to the OpenClaw workspace every time
you commit a change. No manual copying needed after this.

```bash
cat > ~/openclaw/genova-search/.git/hooks/post-commit << 'EOF'
#!/bin/sh
cp -r ~/openclaw/genova-search/skills/* \
  ~/.openclaw/workspace/skills/
echo "✓ Skills synced to ~/.openclaw/workspace/skills/"
EOF

chmod +x ~/openclaw/genova-search/.git/hooks/post-commit
```

Test it:

```bash
cd ~/openclaw/genova-search
git commit --allow-empty -m "test hook"
# Should print: ✓ Skills synced to ~/.openclaw/workspace/skills/
```

---

## Step 4 — Initialise runtime data directories

These directories are gitignored — they hold live data that changes every run.

```bash
cd ~/openclaw/genova-search

# Only creates files if they do not already exist
[ ! -f data/listings.json ] && \
  echo '{"listings": [], "last_updated": null}' > data/listings.json

[ ! -f data/shortlist.md ] && \
  echo '# Genova Shortlist — not yet populated' > data/shortlist.md

mkdir -p logs outreach

# Verify
ls data/ logs/ outreach/
```

---

## Step 5 — Append project context to workspace AGENTS.md

OpenClaw reads one `AGENTS.md` from the workspace root. Do NOT replace it —
append your project context to the bottom of the existing default file.

```bash
# Check the existing file first
tail -5 ~/.openclaw/workspace/AGENTS.md

# Append genova project context
cat ~/openclaw/genova-search/AGENTS.md >> ~/.openclaw/workspace/AGENTS.md

# Verify it was appended (should show genova content at the bottom)
tail -20 ~/.openclaw/workspace/AGENTS.md
```

**Why append and not replace?**
The default `AGENTS.md` contains OpenClaw's own agent behaviour rules.
Replacing it removes those rules and breaks baseline agent behaviour.
Your project instructions sit below and extend the defaults.

---

## Step 6 — Restart the gateway and verify skills

```bash
# Restart gateway (--force kills existing process on the port)
openclaw gateway --force

# Wait 3 seconds for startup
sleep 3

# Verify all five skills are discovered
openclaw skills list
# Should include: genova-market-scout, listing-normalizer-it,
#                 broker-outreach-it, italy-due-diligence, weekly-shortlist-review

# Run health check
openclaw doctor
```

If skills are missing after this, check:

```bash
# Confirm the files are in the right place
ls ~/.openclaw/workspace/skills/genova-market-scout/
# Must contain: SKILL.md

# Check gateway config points to the right workspace
openclaw config get agents.defaults.workspace
# Must return: /Users/<you>/.openclaw/workspace
```

---

## Step 7 — Configure Telegram channel

```bash
# Add your bot (skip if already configured)
openclaw channels add telegram \
  --token <YOUR_BOT_TOKEN> \
  --chat-id <YOUR_CHAT_ID>

# Verify channel is active
openclaw channels list
# Should show: telegram (active)
```

Get your chat ID by messaging your bot and visiting:
`https://api.telegram.org/bot<YOUR_TOKEN>/getUpdates`

Docs: https://docs.openclaw.ai/channels/telegram

---

## Step 8 — Register cron jobs

```bash
# Morning portal scan — 07:30 CEST daily
openclaw cron add \
  --name "genova-morning-scout" \
  --schedule "30 7 * * *" \
  --prompt "Run the genova-market-scout skill: scan all portals, detect deltas, send Telegram digest." \
  --timezone "Europe/Zurich"

# Evening delta scan — 19:00 CEST daily
openclaw cron add \
  --name "genova-evening-scout" \
  --schedule "0 19 * * *" \
  --prompt "Run the genova-market-scout skill: evening scan, focus on price drops and newly disappeared listings." \
  --timezone "Europe/Zurich"

# Weekly review — Sunday 09:00 CEST
openclaw cron add \
  --name "genova-weekly-review" \
  --schedule "0 9 * * 0" \
  --prompt "Run the weekly-shortlist-review skill: full ranked review, benchmark update, action list." \
  --timezone "Europe/Zurich"

# Verify all three are registered
openclaw cron list
```

Note: The `--workspace` flag does not exist on `openclaw cron add`.
The active workspace is read from `openclaw.json` → `agents.defaults.workspace`.

Docs: https://docs.openclaw.ai/automation/cron-jobs

---

## Step 9 — Test the browser profile

```bash
# Open Idealista in the dedicated browser profile
# This sets cookies and preferences for future headless runs
openclaw browser open --profile genova-portals \
  "https://www.idealista.it/vendita-case/genova-genova/"

# Confirm the tab opened
openclaw browser tabs
```

On macOS the browser opens visibly. On WSL2/headless it runs silently —
use `openclaw browser screenshot --profile genova-portals` to verify it loaded.

Docs: https://docs.openclaw.ai/cli/browser

---

## Step 10 — First manual run

Before enabling fully automated Telegram delivery, run one manual scan
to validate extraction quality:

Open a chat session in OpenClaw and send:

> "Run a manual portal scan now using genova-market-scout and show me
> the results before sending anything to Telegram."

Check that:
- At least one listing is extracted with price, sqm, neighbourhood, and URL
- The scout score is populated
- No JSON parse errors in the output

If extraction looks wrong, adjust the relevant SKILL.md and re-run `cp` from Step 2
(or just commit and let the post-commit hook handle it).

---

## Step 11 — Optional: migrate to SQLite

The default `data/listings.json` works well up to ~300 listings.
For a longer search or if jq queries become slow, migrate to SQLite:

```bash
sqlite3 ~/openclaw/genova-search/data/listings.db \
  < ~/openclaw/genova-search/docs/schema.sql

# Verify tables were created
sqlite3 ~/openclaw/genova-search/data/listings.db ".tables"
# Expected: listings  price_history  outreach  due_diligence
```

Once migrated, update `TOOLS.md` to tell the agent to use
`data/listings.db` instead of `data/listings.json`.

---

## Useful manual commands

```bash
# How many listings are tracked
jq '.listings | length' ~/openclaw/genova-search/data/listings.json

# Top 5 by scout score
jq '[.listings[] | select(.scout_score != null)]
  | sort_by(-.scout_score) | .[0:5]
  | .[] | {id,neighbourhood,asking_price_eur,sqm,scout_score}' \
  ~/openclaw/genova-search/data/listings.json

# Show all pending document requests
grep -A3 "received: no" ~/openclaw/genova-search/MEMORY.md

# Cron job status
openclaw cron list --verbose

# Manually trigger a skill run
openclaw agent --message "Run genova-market-scout now, dry run only."

# Sync skills manually (without committing)
cp -r ~/openclaw/genova-search/skills/* ~/.openclaw/workspace/skills/
openclaw gateway --force
```

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `skills list` missing genova skills | Skills not copied to workspace | Re-run Step 2 |
| Skills disappear after gateway restart | Hook not installed | Re-run Step 3 |
| `openclaw.json` edits vanish | Gateway rewrites config on start | Use `openclaw config set` not manual edits |
| Symlink causes "too many levels" error | Circular or escaped symlink | Remove symlink, use real copy |
| `cron add --workspace` error | Flag does not exist | Remove flag, workspace is set globally |
| `skills list --workspace` error | Flag does not exist | Remove flag, use `openclaw agents` to set workspace |
| Browser does not open on WSL2 | No display, but headless works | Add `--no-sandbox` flag, see WSL2 notes |
