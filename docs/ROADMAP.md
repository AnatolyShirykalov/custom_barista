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

No agent running. Done recently (session 8, 2026-12-25): DISK2 second SSD on the bar; LOOK1 gaps and runner tooltip; CTX-DIET; MEM-OFF; six recurring checks; U-1 comment text. Archive: `docs/roadmap-archive/2026-12.md`.

Running (options: away ctx=300k agents=70 lane=10; started 2026-12-27 14:05): pushed e8a8c61 (14:37, all reviewed work); CHIP-VOL2 widget-builder (reused) → `scripts/chip-vol.sh`, `scripts/explain.sh`, `scripts/test.sh`, `scripts/testdata/chip/`, `install.sh`, `docs/design/CHIP-VOL/spec.md`, deploys; after it review, then push from 2ce2713 on.

### Queued next (one agent per item; ranked; unblocked items start together up to the lane target)

Queue: 15/13 (the backlog is empty; new wishes from the user go first)

1. [x] (bad5d76, test row in 495b330; deployed; review: accept) HOVER-EXIT [msg 20261227-073129-claude_setup-373d]: `scripts/hover-tee.py` aborts at exit when the bar holds stdin open after the status command ended, and the exit code is lost. Done when: a test row with stdin held open gets the child's exit code and no crash, tests green, deployed → widget-builder.
2. [x] (495b330; review: fix, done in items 10 and 11) DISK2 size guard: a `scripts/test.sh` row or an `install.sh` warning when `max_value` in `config.toml` (main disk's fill bar) is over 5 % off used + available bytes of `/`; no failure on a machine with another disk size. Done when: a wrong value is reported by name, tests green → widget-builder.
3. [x] (no commit; findings in items 8 and 9) Code review + docs check (recurring, last 2026-12-11): commits 156e063..HEAD, first `scripts/disk2.sh`, `scripts/disk-io.sh`, `scripts/gen-compact.sh` → code-reviewer.
4. [x] (d4e80c6) Docs freshness check (recurring, last 2026-12-11), includes the new disk blocks in `CLAUDE.md` and the rules `intake-not-start`, `challenge-ideas`, `rule-change-sweep` → chore.
5. [x] (no commit: nothing to fix) Dependency updates check (recurring, last 2026-12-11) → dep-updater.
6. [x] (1c9643b, 6b9864f; review: accept) SETUP-73 [msg 20261226-165355-claude_setup-1a6c, 20261227-070805-claude_setup-10cb, 20261227-072826-claude_setup-755f]: roadmap setup v64 → v73, with the `wipe-list` line in `CLAUDE.md`, `review-by-agent` and the page look. After Docs freshness (same files) and with no other agent editing `.claude/`. Done when: `~/.claude/bin/roadmap-stamp check` prints nothing → agent-curator.
7. [x] (d42732f; review: accept) DEPS-NODE (with the v74 stamp: only user-level tools changed): drop `node` from the dependency lists (no script uses it): the Dependency updates row in `docs/ROADMAP.md` and the description in `.claude/agents/dep-updater.md`. After SETUP-73 (same files). Done when: `grep -rnw node` finds neither → small-jobs.
8. [x] (759a98b; deployed; review: accept) HOVER-LIVE: `scripts/hover-daemon.py:350,352`: runner and reboot tooltips keep the text of the first hover and are cut to 6 lines (spec 11). Done when: both are read fresh with up to 11 lines, `disk`/`io` freshness is tested, deployed → widget-builder.
9. [x] (2e418ef, fixes 423cbb6; review: accept) DISK2-T: `scripts/disk2.sh` answers in 2 s also when df ignores TERM; `scripts/disk-io.sh` shows an error when its state file is unwritable and checks the /tmp owner; `scripts/monitor-ddc.sh` failing detect backs off; tests for same device once, btrfs, 2 s limit. Findings: `docs/progress/recurring.md` 2026-12-27 → widget-builder.
10. [x] (7e40716; review: accept) DEPLOY-HINT: `install.sh:50`, `CLAUDE.md:8`, `docs/working-agreements.md:25`, `.claude/agents/widget-builder.md:18` name a step that does not bring config edits to the bars. Done when: all name `./install.sh`, tests green → small-jobs.
11. [x] (a6daa72; deployed; review: accept; its low finding, a hang when stdout is broken and a full stderr pipe is never read, is skipped because i3bar does not start the wrapper that way) HOVER-EXIT2: `scripts/hover-tee.py:86,92` still aborts (exit 134) when stdout breaks or stderr is closed; plus the missing i7 rows in `scripts/test.sh` (just under and over 5 %, a too-big `max_value`). After DISK2-T (same `scripts/test.sh`). Done when: rows for each case, tests green, deployed → widget-builder.
12. [x] (8bbbfda; review: accept) RESEARCHER-LINE: `.claude/agents/researcher.md:22` tells a read-only agent to write new items to the backlog; change to "into your report". After DEPLOY-HINT (same agent does it). Done when: the line says so → small-jobs.
13. [x] (ce482ea; review: accept) SETUP-76 [msg 20261227-141617-claude_setup-5d36]: roadmap setup v74 → v76 (commit in a call of its own after the check and the diff were read; table note; stamps). Done when: `~/.claude/bin/roadmap-stamp check` prints nothing → agent-curator.
14. [x] (spec 2ce2713; af8ce34, 2a9d7d0; deployed; reviews: accept, look d8cb47d; real wheel, click and hover not tried yet) CHIP-VOL [msg 20261227-143347-setup-b39b; user 2026-12-27 in setup: "yes, send a message about the chip volume"]: the sound chip's own `Master` level (ALC1220) as a second number after the volume on both bars, scroll changes it, own icon and hover text. First of the open items (the user asks for it). Steps: spec → bar-designer; build and deploy → widget-builder (also the low review finding `scripts/explain.sh:11`: no "both disks added up" line above "IO ERR"); review → bar-designer and code-reviewer. Done when: both bars show it, scrolling changes what `amixer` reads, `bin/verify-audio-desktop` in `/home/anatoly/projects/setup` is ok with the level back at 75, result sent to setup.
15. [ ] CHIP-VOL2: left click raises the level by at most 12 dB per click (today 7 → 75 is +51 dB in one jump); clearer hover lines 1 and 5, no scroll/click offer in the error popup; texts in `docs/design/CHIP-VOL/review.md`. Also from the code review (`tmp/recurring/review-chipvol-2026-12-27.md`): the scroll guard fails quiet when it can't store the time, takes the time before the lock, stricter rows. Done when: spec, script and rows agree, tests green, deployed → widget-builder.

### Waiting (held on the user, a date or another project; one line each with its hold; back to "Queued next" when the hold clears)

- [ ] COMPACT-HINT: `CLAUDE.md:8` and `.claude/agents/widget-builder.md:18` should add that an edit of `config.toml` needs `scripts/gen-compact.sh` before `./install.sh` (done in `docs/working-agreements.md:25`, 423cbb6). Hold: the user's yes (U-10), the agent declined to edit instruction files on a brief alone → small-jobs.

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

- 2026-12-25: DISK2: second SSD as a grey number and two small fill bars together, read/write speed of both disks added up.
- 2026-12-25: CTX-DIET D1-D4: catch-all agents (all but web-fetch), claude-artifacts, phone widget skills, Consensus skills off in this project; web design skills, caveman, Claude Docs, built-in commands, computer-use skills stay (do not offer again before they change). Log: `docs/decisions.log`.
Older decisions (2026-11-17 to 28): `docs/roadmap-archive/2026-11.md`.


## Open decisions (ask the user)

Each line carries its question text on the same line (E11: `U-16 (keep the end summary? yes / no)`), then `asked <date>` or `ask when <trigger>`; `/wrapup` asks those whose trigger has passed.

- U-1 (post the float-temperature cause as a comment on upstream issue #2351, opened by someone else 2026-12-01, from own GitHub account?). asked 2026-11-17, reworded 2026-12-25; default: waits (no action without the user).
