# Roadmap and session handoff

**Read this first when starting a new Claude Code session.** It lists what is in flight, the next 5-10 items and which decisions are still open; it stays small (≤ ~8 KB). Later items live in `docs/BACKLOG.md` (not read at session start), finished items in `docs/roadmap-archive/`. Whoever starts or finishes a work item edits this file right away (in the same commit when it is tracked).

Scope: whole project: maintenance of the custom_barista i3 status bar (fixing widgets after system upgrades, dependency updates, design/clarity improvements). Background docs: `CLAUDE.md` (conventions and policy), `docs/progress/*.md` (per-workstream status), `docs/working-agreements.md` (user preferences).

## How we work

- The main session coordinates. Work goes to project agents (`.claude/agents/`, never `general-purpose`). Agents run in parallel when they don't conflict (no shared files, one deploy/bar restart at a time); no fixed limit (user, 2026-11-27).
- Mode: away (default for `/roadmap` sessions: interactive, away, quiz or guided; per session: `/roadmap <name> away ctx=300k agents=5 lane=3`; `here` switches back).
- Split work into small tasks a fresh agent can finish in a small context. One item per agent; it stops after it.
- Each agent finishes its item fully, records status in `docs/progress/<workstream>.md`, updates this file, commits its code and **never pushes** (the main session reviews and pushes in batches).
- No waiting agents: long jobs run detached (`nohup … > log/<name>.log 2>&1 &`), capped (`timeout 30m` or an item limit), resumable and safe to kill, and leave a check item under "Background checks" with the check command and the command for the next chunk.
- Every change keeps `bash scripts/test.sh` green and the bar running (both bars show i3status-rs, no error blocks).
- New items go to `docs/BACKLOG.md` unless they are next. `/wrapup` moves finished items verbatim to `docs/roadmap-archive/` (look there for the history of done work) and refills "Queued next" from the backlog.
- My action items live in `docs/USER_TODO.html` (U-1, U-2, …; links, pictures); refresh it whenever an item on the user appears or is done, at every session start and at `/wrapup`.
- Deploy = `./install.sh --yes` (config-only edits: `i3-msg restart`); agents may do it without asking after the checks pass.

Work items are checkboxes (`- [ ]` / `1. [ ]`, `[x]` when done) so the status line can count them ("roadmap done/total +N backlog, M done").

## In flight

No agent running. Done recently (2026-12-11, session 7): H14/H14b ddcutil detect serialised + cached, failures keep state (journal check at next logins, setup roadmap verifies); R2/R2b install.sh writes statusline.d conf + small fixes; A1, P1-P5 claude_setup process rules (mailbox, stamp, session options, W13-W25 templates, html-only USER_TODO); recurring Docs freshness, Code review, Dependency updates. Archive: `docs/roadmap-archive/2026-12.md`.

### Queued next (one agent each, in order)

_(empty; backlog empty too. Next: recurring checks with oldest Last run: Agent roster, Context diet, Git hygiene, Backlog tidy, Look/usability, all 2026-11-27)_

### Background checks

Long detached jobs started by agents: `check` command, done when, follow-up. Main session checks between agents, removes finished items.

- R2 leftover: old marker line in `~/.claude/bin/claude-statusline` (tap runs twice, harmless); waits on msg 20261211-194745-custom_barista-bd87 to claude_setup. Check: `grep -c "custom_barista: rate_limits tap" ~/.claude/bin/claude-statusline` = 0 → remove this line.

## Recurring checks

After about every 3 feature tasks, run the check with the oldest last-run date (one agent each, dated note in `docs/progress/recurring.md`).

| Check | Agent | What | Last run |
|---|---|---|---|
| Agent roster | `agent-curator` | revise `.claude/agents/*`: tighten, split, merge, add specialists for upcoming work no agent fits, retire unused; evidence from recent reports and items that lacked a specialist; each agreement about one role is also in that agent's file (grep the agent file for its key words); an item a built-in catch-all did, or research across several sources, gets a specialist (`researcher` template) | 2026-11-27 |
| Context diet | `context-auditor` | tools, MCP servers, connectors, plugins, skills, user agents loaded here but unused/unrelated; context cost; main session asks the user which to disable per project, applies, checks `/context` | 2026-11-27 |
| Git hygiene | `repo-janitor` | anything tracked that shouldn't be (build output, logs, dumps, caches, large binaries, local config, secrets); `.gitignore` gaps; safe `git rm --cached` | 2026-11-27 |
| Backlog tidy | `chore` | monthly: drop or merge stale, superseded or duplicate backlog items, check each still has an agent and a done condition; never touch the roadmap's queue | 2026-11-27 |
| Docs freshness | `chore` | `CLAUDE.md` and `docs/working-agreements.md` still match the code and setup; agreements file under 150 lines (reasons and history to a `-history.md` file next to it, contradicting lines merged into one; two of my own rules in conflict: ask me in one line); `/roadmap` command at most 2,100 words; USER_TODO page: no status words ("now", "running", "agents will", "agents are") outside the top comment, and every decision page linked from the "Decide" section; `~/.claude/bin/user-todo-caps docs/USER_TODO.html --check` passes (over a cap: move the oldest optional items to the backlog file, rewrite long items, and name the moved U-codes in the report) | 2026-12-11 |
| Dependency updates | `dep-updater` | i3status-rs installed vs latest release, changelog breaking config changes grep'd in config.toml/scripts, script deps (jq, xclip, yad, nvidia-smi, xdotool, node) present and formats unchanged; fix keys, backlog the rest | 2026-12-11 |
| Look/usability pass | `bar-designer` | screenshot the bar; clarity, colors, stable widths, glyphs render; findings → backlog | 2026-11-27 |
| Widget health | `chore` | every block shows real data on this machine: `bash scripts/test.sh`, smoke `(sleep 6) \| timeout 6 i3status-rs $PWD/config.toml` (and compact.toml), grep `ERR`/`not found`/`error`; after system upgrades check nvidia-smi, hwmon, pulse, sysfs formats; failures → backlog for `widget-builder` | 2026-11-28 |
| Code review + docs | `code-reviewer` | review diffs since last run; README block list and CLAUDE.md match the code | 2026-12-11 |


## Decisions made

Older decisions (2026-11-17/18): `docs/roadmap-archive/2026-11.md`.

- 2026-11-28: G1e network-drop (`net`) check waived by user (rare case, no need for perfect resilience); live job check passed.
- 2026-11-28: M1 Q1 = B: brightness and contrast as two side-by-side fields, scroll over the one to change.
- 2026-11-27: G1 Q1 idle look = A (always shown, grey `0/4  +0`, fixed width); already built.
- 2026-11-27: runner block project list comes from the runner log (repo_url), the projects file is only an optional extra; U-4 dropped.
- 2026-11-27: drop runner metrics for both users (replaces the metrics part of G1 option C): running count from `journalctl --user`, concurrent from config.toml, pending via API token; no TCP port.
- 2026-11-27: G1 runner queue block data source C: running count from runner metrics (enable listen_address, restart runner) + pending jobs via GitLab API (read_api token in 0600 file, project id list).
- 2026-11-20: T1 picks: Q1 B remove middle-click popups (hover only), Q2 A 500 ms delay then instant while sliding.

## Open decisions (ask the user)

Each line carries `asked <date>` or `ask when <trigger>`; `/wrapup` asks those whose trigger has passed.

- Post the upstream issue `docs/design/D3-i3status-rust/upstream-issue.html` (user action, from own GitHub account). asked 2026-11-17, still pending 2026-12-11 (USER_TODO U-1); default: waits (no action without the user).
