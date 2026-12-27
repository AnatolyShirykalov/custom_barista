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

Running: widget-builder (CHIP-VOL2 review fixes: guard rows, late event, hover wording) → `scripts/chip-vol.sh`, `scripts/test.sh`, `docs/design/CHIP-VOL/spec.md`, `docs/progress/widgets.md`, deploys; started 2026-12-27 15:25, session 10 (options: away ctx=300k agents=70 lane=10). Design review accepted (36f8266); code review of 61bc361: two fixes (medium: no row for the absolute-difference rule; low: a late event lets the next raise count too early). Next: `code-reviewer` on the fix commit and 36f8266, one real wheel notch, click and hover while the user is idle → `chore`, tick, push (nothing since 9e7ad51 is pushed).

### Queued next (one agent per item; ranked; unblocked items start together up to the lane target)

Queue: 2/13 (short: the backlog is empty; new wishes from the user go first)
Backlog 2026-12-27: 0 free, 0 held

1. [ ] CHIP-VOL2 (61bc361, deployed; needs review and one real wheel notch, click and hover; with the user's change of 2026-12-27: the bar shows 0-100 like brightness and contrast, dB only in the tooltip): left click raises the level by at most 12 dB per click; clearer hover text, no scroll/click offer in the error popup (`docs/design/CHIP-VOL/review.md`); the scroll guard fails quiet when it can't store the time and takes the time before the lock; stricter rows. Done when: spec, script and rows agree, tests green, deployed, agent review accepted; a real wheel notch, click and hover on a bar were tried once (user idle, or the user says it works) → widget-builder.

2. [ ] GEN-COMPACT-ARGS: `scripts/gen-compact.sh --help` writes a stray file named `--help` into the current folder (seen by the code review 2026-12-27); refuse an argument that starts with `-`, except `-` alone (stdout). after CHIP-VOL2 (shares `scripts/test.sh`). Done when: the call exits non-zero, writes no file, one test row covers it, tests green → small-jobs.

### Waiting (held on the user, a date or another project; one line each with its hold; back to "Queued next" when the hold clears)

- [ ] Look/usability pass and Widget health (recurring): both triggers are true (new chip volume block, changed block scripts), but both ran 2026-12-25, at most once in 7 days. hold: date 2027-01-01 → bar-designer, chore.

### Background checks

Long detached jobs started by agents: `check` command, done when, follow-up. Main session checks between agents, removes finished items.

none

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

- U-1 (post the float-temperature cause as a comment on upstream issue #2351, opened by someone else 2026-12-01, from own GitHub account?). asked 2026-11-17, reworded 2026-12-25; default: waits (no action without the user).
