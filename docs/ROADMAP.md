<!-- roadmap-init v64 -->
# Roadmap and session handoff

**Read this first when starting a new Claude Code session.** It lists what is in flight, the next 5-10 items and which decisions are still open; it stays small (≤ ~8 KB). Later items live in `docs/BACKLOG.md` (not read at session start), finished items in `docs/roadmap-archive/`. Whoever starts or finishes a work item edits this file right away (in the same commit when it is tracked).

Scope: whole project: maintenance of the custom_barista i3 status bar (fixing widgets after system upgrades, dependency updates, design/clarity improvements). Background docs: `CLAUDE.md` (conventions and policy), `docs/progress/*.md` (per-workstream status), `docs/working-agreements.md` (user preferences).

## How we work

- The main session coordinates. Work goes to project agents (`.claude/agents/`, never `general-purpose`). Agents run in parallel when they don't conflict (no shared files, one deploy/bar restart at a time); no fixed limit (user, 2026-11-27). While writers overlap only the main session edits the roadmap/USER_TODO. Lane target = `lane=<n>` of the session-options line. At the start and after every completion, before reviewing, count the agents running and start unblocked items in the same message until the target is reached or none is left. When "Queued next" has no unblocked item for a free lane, move the top unblocked backlog items older than this run into it (mark "pulled <date> for a free lane") and start them. Before an item enters "Queued next" or starts, check it is not done already (`git log --oneline -i --grep=<item code or key word>`, its progress note); done or superseded work gets ticked with the commit, not started. A hold covers only the step that needs it; a serial rule (`after <item>`) holds back only the items it names. Below the target, write one line: "lanes: <k>/<n> running; not started: <item> (<hold>), …".
- Mode: away (default for `/roadmap` sessions: interactive, away, quiz or guided; per session: `/roadmap away ctx=300k agents=5 lane=3`, with several roadmaps the name comes first; `here` switches back; keep this line here).
- A request in the `/roadmap` arguments is one more item: it starts first and the other lanes fill from "Queued next" as usual, unless the notes limit the run ("only this", "nothing from the backlog").
- Split work into small tasks a fresh agent can finish in a small context: one item per brief (with Done when/check); the agent stops after it. Reuse a finished agent for the next item by SendMessage (this session only, same role and model tier) when its "completed" usage shows ≤ 50k tokens and ≤ 15 tool uses and you send within 4 min (cache still warm), or when its knowledge fits (spec writer reviews the build, builder fixes its own review findings, auditor does the follow-up) and it stayed ≤ 80k tokens. Otherwise start a new agent; mark a reuse "(reused)" in "In flight".
- Each agent finishes its item fully, records status in `docs/progress/<workstream>.md`, reports the roadmap line (the main session writes it), commits its code (pushing: only the push item, under the push policy below).
- Push policy: `mode=solo; remote=origin; default=master; batch=10m; ours=claude/*; integration=none` (user 2026-12-20; agents push under it as `/roadmap` says; change only on the user's word).
- No waiting agents: long jobs run detached (`nohup … > log/<name>.log 2>&1 &`), capped (`timeout 30m` or an item limit), resumable and safe to kill, and leave a check item under "Background checks" with the check command and the command for the next chunk.
- Every change keeps `bash scripts/test.sh` green and the bar running (both bars show i3status-rs, no error blocks).
- Name every file by its full path, never a bare file name: absolute (`/home/…/file`) in anything the user reads (replies, agent reports, USER_TODO text, decision pages), from the project root in the roadmap, backlog, progress notes and docs (HTML `href`/`src` stay relative so links work).
- New items go to `docs/BACKLOG.md` unless they are next. `/wrapup` moves finished items verbatim to `docs/roadmap-archive/` (look there for the history of done work) and refills "Queued next" from the backlog.
- My action items live in `docs/USER_TODO.html` (U-1, U-2, …; links, pictures); refresh it whenever an item on the user appears or is done, at every session start and at `/wrapup`.
- Deploy = `./install.sh --yes` (config-only edits: `i3-msg restart`); agents may do it without asking after the checks pass.

Work items are checkboxes (`- [ ]` / `1. [ ]`, `[x]` when done) so the status line can count them ("roadmap done/total +N backlog, M done").

## In flight

Recurring checks round (session 8, 2026-12-25): all but Docs freshness, Dependency updates and Code review (last 2026-12-11). Done this session: U-1 comment text (e2e4c6a); MEM-OFF auto-memory emptied, three agreement slugs added (9f14d9f); Git hygiene (f87df48); Agent roster (4751e32); Context diet (CTX-DIET D1-D4 applied in `.claude/settings.local.json`, untracked); Widget health + Backlog tidy (285 tests pass, both bars fine); Look/usability pass (two small fixes → LOOK1). Notes merged into `docs/progress/recurring.md`. Done recently (2026-12-11, session 7): H14/H14b ddcutil detect serialised + cached, failures keep state (journal check at next logins, setup roadmap verifies); R2/R2b install.sh writes statusline.d conf + small fixes; A1, P1-P5 claude_setup process rules (mailbox, stamp, session options, W13-W25 templates, html-only USER_TODO); recurring Docs freshness, Code review, Dependency updates. Archive: `docs/roadmap-archive/2026-12.md`.

Running (started 19:50; options: away ctx=300k agents=70 lane=10): widget-builder → `scripts/monitor-ddc.sh`, `scripts/runner-queue.sh`, `scripts/test.sh`, `scripts/testdata/` (LOOK1); bar-designer → `docs/design/DISK2-second-ssd/` (DISK2 a);

### Queued next (one agent per item; ranked; unblocked items start together up to the lane target)

1. [ ] DISK2 (user 2026-12-25): the bar shows something about the second SSD (`/data2`, ext4 on `/dev/mapper/data2`, NVMe `nvme1n1`, fstab `nofail`), without a second copy of the disk block: that takes too much space and adds noise. (a) spec + decision page `docs/design/DISK2-second-ssd/` → bar-designer; (b) after (a): build the recommended option → widget-builder; (c) after (b): review → bar-designer. Done when: free space and trouble on `/data2` can be seen on both bars per the spec, tests green, deployed.
2. [ ] LOOK1 (Look pass 2026-12-25): (1) `scripts/monitor-ddc.sh:54` drop the extra outer space so the gaps around brightness and contrast are even; (2) `scripts/runner-queue.sh` `list()`: no idle hover header ending in ":" with nothing below. Done when: tests green, gaps even on the live bar → widget-builder.
3. [ ] Push batch (after LOOK1 is reviewed) → chore.

### Waiting (held on the user, a date or another project; one line each with its hold; back to "Queued next" when the hold clears)

none

### Background checks

Long detached jobs started by agents: `check` command, done when, follow-up. Main session checks between agents, removes finished items.

- CTX-DIET: next session start. Agents and `mcp__claude-artifacts` went off live 2026-12-25. Check: the five skills are absent from the session's listings, and its start size is under ~45.5k tokens (was ~47.6k) → remove this line; an item still listed: try its frontmatter name.

## Recurring checks

After about every 3 feature tasks, run the check with the oldest last-run date (one agent each, dated note in `docs/progress/recurring.md`). Cheap checks (under ~20K tokens each) may share one agent and one "Last run" date: Docs freshness + Backlog tidy.

| Check | Agent | What | Last run |
|---|---|---|---|
| Agent roster | `agent-curator` | revise `.claude/agents/*`: tighten, split, merge, add specialists for upcoming work no agent fits, retire unused; evidence from recent reports and items that lacked a specialist; each agreement about one role is also in that agent's file (grep the agent file for its key words); an item a built-in catch-all did, or research across several sources, gets a specialist (`researcher` template) | 2026-12-25 |
| Context diet | `context-auditor` | tools, MCP servers, connectors, plugins, skills, user agents loaded here but unused/unrelated; context cost; main session asks the user which to disable per project, applies, checks `/context` | 2026-12-25 |
| Git hygiene | `repo-janitor` | anything tracked that shouldn't be (build output, logs, dumps, caches, large binaries, local config, secrets); `.gitignore` gaps; safe `git rm --cached` | 2026-12-25 |
| Backlog tidy | `chore` | monthly: over 80 open items (`grep -c '\[ \]'`), run `backlog-merger` first (unites connected items, ≤ 25 groups, at most every 14 days); then drop or merge stale, superseded or duplicate backlog items, list decision questions open for more than 14 days (ask again in one line, write an assumption, or drop), check each still has an agent and a done condition; never touch the roadmap's queue | 2026-12-25 |
| Docs freshness | `chore` | `CLAUDE.md` and `docs/working-agreements.md` still match the code and setup; agreements file under 150 lines (reasons and history to its `-history.md` file, contradicting lines merged into one; two of my own rules in conflict: ask me in one line); `/roadmap` command at most 2,100 words; USER_TODO page: no status words ("now", "running", "agents will", "agents are") outside the top comment, and every decision page linked from the "Decide" section; for each agreement dated since the last run, run `~/.claude/bin/rule-sweep` with its old-rule words and fix or queue every hit; `~/.claude/bin/user-todo-caps docs/USER_TODO.html --check` passes (over a cap: move the oldest optional items to the backlog file, rewrite long items, and name the moved U-codes in the report; lists h3_without_opener, note_without_why, checked_missing, checked_over_7d: rewrite or re-check the item and stamp it with roadmap-todo checked, or delete it) | 2026-12-11 |
| Dependency updates | `dep-updater` | i3status-rs installed vs latest release, changelog breaking config changes grep'd in config.toml/scripts, script deps (jq, xclip, yad, nvidia-smi, xdotool, node) present and formats unchanged; fix keys, backlog the rest | 2026-12-11 |
| Look/usability pass | `bar-designer` | screenshot the bar; clarity, colors, stable widths, glyphs render; findings → backlog | 2026-12-25 |
| Widget health | `chore` | every block shows real data on this machine: `bash scripts/test.sh`, smoke `(sleep 6) \| timeout 6 i3status-rs $PWD/config.toml` (and compact.toml), grep `ERR`/`not found`/`error`; after system upgrades check nvidia-smi, hwmon, pulse, sysfs formats; failures → backlog for `widget-builder` | 2026-12-25 |
| Code review + docs | `code-reviewer` | review diffs since last run; README block list and CLAUDE.md match the code | 2026-12-11 |


## Decisions made

- 2026-12-25: CTX-DIET D1-D4: catch-all agents (all but web-fetch), claude-artifacts, phone widget skills, Consensus skills off in this project; web design skills, caveman, Claude Docs, built-in commands, computer-use skills stay (do not offer again before they change). Log: `docs/decisions.log`.
Older decisions (2026-11-17/18): `docs/roadmap-archive/2026-11.md`.

- 2026-11-28: G1e network-drop (`net`) check waived by user (rare case, no need for perfect resilience); live job check passed.
- 2026-11-28: M1 Q1 = B: brightness and contrast as two side-by-side fields, scroll over the one to change.
- 2026-11-27: G1 Q1 idle look = A (always shown, grey `0/4  +0`, fixed width); already built.
- 2026-11-27: runner block project list comes from the runner log (repo_url), the projects file is only an optional extra; U-4 dropped.
- 2026-11-27: drop runner metrics for both users (replaces the metrics part of G1 option C): running count from `journalctl --user`, concurrent from config.toml, pending via API token; no TCP port.
- 2026-11-27: G1 runner queue block data source C: running count from runner metrics (enable listen_address, restart runner) + pending jobs via GitLab API (read_api token in 0600 file, project id list).
- 2026-11-20: T1 picks: Q1 B remove middle-click popups (hover only), Q2 A 500 ms delay then instant while sliding.

## Open decisions (ask the user)

Each line carries its question text on the same line (E11: `U-16 (keep the end summary? yes / no)`), then `asked <date>` or `ask when <trigger>`; `/wrapup` asks those whose trigger has passed.

- U-1 (post the float-temperature cause as a comment on upstream issue #2351, opened by someone else 2026-12-01, from own GitHub account?). asked 2026-11-17, reworded 2026-12-25; default: waits (no action without the user).
