<!-- roadmap-init v76 -->
# Roadmap and session handoff

**Read this first when starting a new Claude Code session.** It lists what is in flight, the next lane target + 3 items and which decisions are still open; it stays small (≤ ~8 KB). Later items live in `docs/BACKLOG.md` (not read at session start), finished items in `docs/roadmap-archive/`. The main session edits this file right away when a work item starts or finishes.

Scope: whole project: maintenance of the custom_barista i3 status bar (fixing widgets after system upgrades, dependency updates, design/clarity improvements). Background docs: `CLAUDE.md` (conventions and policy), `docs/progress/*.md` (per-workstream status), `docs/working-agreements.md` (user preferences).

## How we work

- The main session coordinates. Work goes to project agents (`.claude/agents/`, never `general-purpose`). Agents run in parallel when they don't conflict (no shared files, one deploy/bar restart at a time); no fixed limit (user, 2026-11-27). Only the main session edits the roadmap/USER_TODO, unless a brief names the file as that agent's path. Lane target = `lane=<n>` of the session-options line. At the start and after every completion, before any review, count the agents running and start unblocked items in the same message until the target is reached or none is left. When "Queued next" has no unblocked item for a free lane, move the top unblocked backlog items older than this run into it (mark "pulled <date> for a free lane") and start them. Before an item enters "Queued next" or starts, check it is not done already (`git log --oneline -i --grep=<item code or key word>`, its progress note); done or superseded work gets ticked with the commit, not started. A hold covers only the step that needs it; a serial rule (`after <item>`) holds back only the items it names. Below the target, write one line: "lanes: <k>/<n> running; not started: <item> (<hold>), …".
- Mode: away (default for `/roadmap` sessions: interactive, away, quiz or guided; per session: `/roadmap away ctx=300k agents=5 lane=3`, with several roadmaps the name comes first; `here` switches back; keep this line here).
- A request in the `/roadmap` arguments is one more item: it starts first and the other lanes fill from "Queued next" as usual, unless the notes limit the run ("only this", "nothing from the backlog").
- Split work into small tasks a fresh agent can finish in a small context: one item per brief (with Done when/check); the agent stops after it. Reuse a finished agent for the next item by SendMessage (this session only, same role and model tier) when its "completed" usage shows ≤ 50k tokens and ≤ 15 tool uses and you send within 4 min (cache still warm), or when its knowledge fits (spec writer reviews the build, builder fixes its own review findings, auditor does the follow-up) and it stayed ≤ 80k tokens. Otherwise start a new agent; mark a reuse "(reused)" in "In flight".
- Each agent finishes its item fully, records status in `docs/progress/<workstream>.md`, puts the lines for this file into its report (only the main session edits it, unless the brief names it as that agent's path), commits its code (pushing: only the push item, under the push policy below).
- Push policy: `mode=solo; remote=origin; default=master; batch=10m; ours=claude/*; integration=none` (user 2026-12-20; agents push under it as `/roadmap` says; change only on the user's word).
- No waiting agents: long jobs run detached (`nohup … > log/<name>.log 2>&1 &`), capped (`timeout 30m` or an item limit), resumable and safe to kill, and leave a check item under "Background checks" with the check command and the command for the next chunk.
- Every change keeps `bash scripts/test.sh` green and the bar running (both bars show i3status-rs, no error blocks).
- Name every file by its full path, never a bare file name: absolute (`/home/…/file`) in anything the user reads (replies, agent reports, USER_TODO text, decision pages), from the project root in the roadmap, backlog, progress notes and docs (HTML `href`/`src` stay relative so links work).
- New items go to `docs/BACKLOG.md` unless they are next. `/wrapup` moves finished items verbatim to `docs/roadmap-archive/` (look there for the history of done work) and refills "Queued next" from the backlog.
- My action items live in `docs/USER_TODO.html` (U-1, U-2, …; links, pictures); refresh it whenever an item on the user appears or is done, at every session start and at `/wrapup`.
- Deploy = `./install.sh --yes` (config edits too: the bars read the generated copies in `~/.config/custom_barista/`); agents may do it without asking after the checks pass.

Work items are checkboxes (`- [ ]` / `1. [ ]`, `[x]` when done) so the status line can count them ("roadmap done/total +N backlog, M done").

## In flight

Done recently (session 9, 2026-12-27): chip volume block live on both bars; hover-tee crashes; fresh 11-line runner and reboot tooltips; disk scripts that survive a hung df; disk size guard; code review, docs and dependency checks; setup v64 → v76. Archive: `docs/roadmap-archive/2026-12.md`.

Running: small-jobs (fixes the review findings on the SETUP-V77 decision page 62364c0, started 2026-12-27 16:08) → `docs/design/SETUP-V77/questions.html`, `docs/USER_TODO.html`; then a short review (session 10; options: away ctx=300k agents=70 lane=10). Pushed: e02c4c3 → origin/master (2026-12-27, 439 tests pass); everything up to it is reviewed. Next: the CHIP-VOL2 real try when the user is idle → `chore` (the agent that wrote `tmp/chip-vol/try.py`, dry runs pass). Optional wording for the hover text's last line: `docs/design/CHIP-VOL/review.md`, only with the next edit of the block.

### Queued next (one agent per item; ranked; unblocked items start together up to the lane target)

Queue: 3/13 (short: the backlog is empty; new wishes from the user go first)
Backlog 2026-12-27: 0 free, 0 held

1. [ ] CHIP-VOL2 (61bc361, cafeccf; built, reviewed, deployed): only the real try is left: hover, wheel and click once on the DP-0 bar. The chip level is raw 79 (bar 91) since 2026-12-27 15:37:07, probably the user's own wheel notch; leave it and end the try there. hold: the user idle for 120 s (see Background checks). Done when: `tmp/chip-vol/try.py` (untracked, six steps) ran and matches the spec, or the user says it works → chore.

2. [x] GEN-COMPACT-ARGS (d2d847b, reviewed, 439 tests pass): `scripts/gen-compact.sh --help` writes a stray file named `--help` into the current folder (seen by the code review 2026-12-27); refuse an argument that starts with `-`, except `-` alone (stdout). after CHIP-VOL2 (shares `scripts/test.sh`). Done when: the call exits non-zero, writes no file, one test row covers it, tests green → small-jobs.

3. [ ] SETUP-V77 [msg 20261227-160433-claude_setup-c519]: upgrade the roadmap setup v76 to v77 (request from claude_setup, which names a user decision of 2026-12-27, its U-67: commits reach master only after an agent that did not write them accepted them; also plainer wording and answer buttons in pages). Two steps: (a) done: 23 gaps in `tmp/setup-v77/gaps.md` (untracked): 15 wording and page changes, 8 about pushing; (b) apply it in `.claude/`, USER_TODO and add `; review=before` to the `Push policy:` line. hold for (b): the user's own word, because the policy line changes only on that and `/roadmap-init upgrade` applies what the user picks. Done when: check shows no gap, first `push-policy ready` output sent back → chore, `code-reviewer`.

### Waiting (held on the user, a date or another project; one line each with its hold; back to "Queued next" when the hold clears)

- [ ] Look/usability pass and Widget health (recurring): both triggers are true (new chip volume block, changed block scripts), but both ran 2026-12-25, at most once in 7 days. hold: date 2027-01-01 → bar-designer, chore.

### Background checks

Long detached jobs started by agents: `check` command, done when, follow-up. Main session checks between agents, removes finished items.

- User idle for the CHIP-VOL2 try: a background wait of this session (started 2026-12-27 15:42, at most 30 min) ends when the user is idle. By hand: `python3 tmp/chip-vol/idle.py` prints the idle seconds; at 120 or more start the `chore` agent with `python3 tmp/chip-vol/try.py`.

## Recurring checks

A check is due when its "Runs when" cell is true (counted from "Last run") or it was never run (`recurring-cadence`; one agent each, dated note in `docs/progress/recurring.md`). Due checks may run in parallel when they don't conflict (user, 2026-11-27), oldest "Last run" first, a trigger check at most once in 7 days. Outside changes keep a calendar date, code review its rhythm (about every 3 feature tasks). After three runs in a row that found nothing, a check runs half as often: at every second trigger, or at twice its calendar interval; a finding resets this. Code review and every "at least every" limit are never halved. Cheap checks (under ~20K tokens each) due together may share one agent and one "Last run" date: Docs freshness + Backlog tidy.

| Check | Agent | Runs when | What | Last run |
|---|---|---|---|---|
| Agent roster | `agent-curator` | an item had no fitting agent, or two reports failed the same way; at least every 30 days | revise `.claude/agents/*`: tighten, split, merge, add specialists for upcoming work no agent fits, retire unused; evidence from recent reports and items that lacked a specialist; each agreement about one role is also in that agent's file (grep the agent file for its key words); an item a built-in catch-all did, or research across several sources, gets a specialist (`researcher` template) | 2026-12-25 |
| Context diet | `context-auditor` | a tool, MCP server, plugin, skill or user agent was installed; at least every 60 days (connectors change outside) | tools, MCP servers, connectors, plugins, skills, user agents loaded here but unused/unrelated; context cost; main session asks the user which to disable per project, applies, checks `/context` | 2026-12-25 |
| Git hygiene | `repo-janitor` | commits added a new top-level folder or file type; at least every 60 days | anything tracked that shouldn't be (build output, logs, dumps, caches, large binaries, local config, secrets); `.gitignore` gaps; safe `git rm --cached` | 2026-12-25 |
| Backlog tidy | `chore` | monthly, or over 80 open items and 14 days since the last run | over 80 open items (`grep -c '\[ \]'`), run `backlog-merger` first (unites connected items, ≤ 25 groups, at most every 14 days); then drop or merge stale, superseded or duplicate backlog items, list decision questions open for more than 14 days (ask again in one line, write an assumption, or drop), check each still has an agent and a done condition; never touch the roadmap's queue | 2026-12-25 |
| Docs freshness | `chore` | `CLAUDE.md`, an agreement or the setup changed | `CLAUDE.md` and `docs/working-agreements.md` still match the code and setup; agreements file under 150 lines (reasons and history to its `-history.md` file, contradicting lines merged into one; two of my own rules in conflict: ask me in one line); `/roadmap` command at most 2,100 words; USER_TODO page: no status words ("now", "running", "agents will", "agents are") outside the top comment, and every decision page linked from the "Decide" section; for each agreement dated since the last run, run `~/.claude/bin/rule-sweep` with its old-rule words and fix or queue every hit; `~/.claude/bin/user-todo-caps docs/USER_TODO.html --check` passes (over a cap: move the oldest optional items to the backlog file, rewrite long items, and name the moved U-codes in the report; lists h3_without_opener, note_without_why, checked_missing, checked_over_7d: rewrite or re-check the item and stamp it with roadmap-todo checked, or delete it) | 2026-12-27 |
| Dependency updates | `dep-updater` | monthly (outside changes), or a system upgrade changed `i3status-rust` | i3status-rs installed vs latest release, changelog breaking config changes grep'd in config.toml/scripts, script deps (jq, xclip, yad, nvidia-smi, xdotool) present and formats unchanged; fix keys, backlog the rest | 2026-12-27 |
| Look/usability pass | `bar-designer` | a visible block, icon, colour or popup changed; at least every 60 days | screenshot the bar; clarity, colors, stable widths, glyphs render; findings → backlog | 2026-12-25 |
| Widget health | `chore` | a system upgrade (kernel, nvidia, pipewire/wireplumber, i3status-rust) or a block script changed; at least every 30 days | every block shows real data on this machine: `bash scripts/test.sh`, smoke `(sleep 6) \| timeout 6 i3status-rs $PWD/config.toml` (and compact.toml), grep `ERR`/`not found`/`error`; after system upgrades check nvidia-smi, hwmon, pulse, sysfs formats; failures → backlog for `widget-builder` | 2026-12-25 |
| Code review + docs | `code-reviewer` | about every 3 feature tasks | review diffs since last run; README block list and CLAUDE.md match the code | 2026-12-27 |


## Decisions made

- 2026-12-27: CHIP-VOL: the chip level is a plain number 0-100 on the bar (normal 86, grey), the dB value only in the tooltip.
- 2026-12-25: DISK2: second SSD as a grey number and two small fill bars together, read/write speed of both disks added up.
- 2026-12-25: CTX-DIET D1-D4: catch-all agents (all but web-fetch), claude-artifacts, phone widget skills, Consensus skills off in this project; web design skills, caveman, Claude Docs, built-in commands, computer-use skills stay (do not offer again before they change). Log: `docs/decisions.log`.
Older decisions (2026-11-17 to 28): `docs/roadmap-archive/2026-11.md`.


## Open decisions (ask the user)

Each line carries its question text on the same line (E11: `U-16 (keep the end summary? yes / no)`), then `asked <date>` or `ask when <trigger>`; `/wrapup` asks those whose trigger has passed.

- U-11 (SETUP-V77: should the push tool refuse commits no other agent accepted, and take the v77 wording and page changes? `docs/design/SETUP-V77/questions.html`). asked 2026-12-27; recommended: yes to both; default: waits, nothing applied.
- U-1 (post the float-temperature cause as a comment on upstream issue #2351, opened by someone else 2026-12-01, from own GitHub account?). asked 2026-11-17, reworded 2026-12-25; default: waits (no action without the user).
