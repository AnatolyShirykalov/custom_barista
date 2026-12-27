# Working agreements

User preferences for how work runs in this repo. Commands and agents cite them by slug. On a change keep the old rule as "Earlier rule (date)". Preferences and state live in the repo, not in Claude Code auto-memory, so they carry across machines.

## Specialist agents (`specialists`, workflow; 2026-11-17)
*Work goes to project agents, never general-purpose.*
The main session coordinates; each item goes to the matching agent in `.claude/agents/` (`widget-builder`, `dep-updater`, `bar-designer`, `chore`, `researcher`, `code-reviewer`, `agent-curator`, `repo-janitor`, `context-auditor`, `small-jobs`, `source-collector`, `lane-filler`, `backlog-merger`). Reports ≤10 lines. One item per agent.
**Why:** set up with /roadmap-init.
**How to apply:** no specialist fits → note it for the Agent roster check. [[parallel-ok]]

## Parallel agents when no conflict (`parallel-ok`, workflow; 2026-11-27, replaces one-at-a-time from 2026-11-17)
*Run agents in parallel, no fixed limit, as long as they don't conflict.*
**Why:** user: "you can run things in parallel, no limits if the subagents don't conflict".
**How to apply:** parallel only for items with disjoint files; only one agent deploys/restarts the bar at a time; dependent items still wait for the final notification. The main session commits only named paths while agents run. [[specialists]]

## Batched push (`batched-push`, git; 2026-12-20, replaces the rule from 2026-11-17)
*Agents push in batches under the roadmap's `Push policy:` line (solo repo, `master`).*
Push about every 5 reviewed items, and always before `/clear`, at wrapup, before a tag. Reviewed work is never left unpushed.
**Why:** user 2026-12-20 (typed in the claude_setup session, for every roadmap): "agents should be able to push. The push rules could be different in every roadmap. If there are no other contributors, then almost no limitations: the agent can push whenever a batch of commits is ready, but still it should be a batch".
**How to apply:** pushing is its own item (`chore`): it takes the accepted hash from `~/.claude/bin/push-policy ready`, tests it, runs `~/.claude/bin/push-policy check master <full hash>`, then pushes that hash. User 2026-12-27: only commits accepted by an agent that did not write them reach master (`review=before`). Other agents' commit rule stays "Do not push unless the prompt says so". [[deploy-freely]]
Earlier rule (2026-11-17, user picked "Batched push, deploy freely"): agents commit, never push; main session pushes in batches.

## Deploy freely (`deploy-freely`, deploy; 2026-11-17)
*Installing and restarting the live bar needs no confirmation.*
After checks pass: `./install.sh --yes` (config edits need it too, because the bars read the generated copies in `~/.config/custom_barista/`; `install.sh` only copies `compact.toml`: after an edit of `config.toml` run `scripts/gen-compact.sh`, then `./install.sh`); verify both bars run i3status-rs with no error blocks.
**Why:** user picked "Batched push, deploy freely".
**How to apply:** builders deploy their own finished item. [[batched-push]]

## Model tiers (`model-tiers`, workflow; 2026-11-17)
*Top model only for the hardest ~10 % of judgement items; middle model for judgement agents; sonnet for mechanical ones.*
Top: hard diagnosis, second try after a failed fix, specs many items build on (mark `(top)` in the roadmap). Sonnet: `chore`, `dep-updater`-style runs.
**Why:** set up with /roadmap-init.
**How to apply:** state the tier in one line before each judgement item.

## Recurring checks (`recurring-checks`, workflow; 2026-11-17, changed 2026-12-27 with roadmap-init v73: default, not asked)
*A check runs when its "Runs when" cell is true, oldest "Last run" first, a trigger check at most once in 7 days; code review keeps its rhythm (about every 3 feature tasks); after three empty runs a check runs half as often (never code review or an "at least every" limit).*
Rows: Agent roster, Context diet, Git hygiene, Backlog tidy (monthly), Docs freshness, Dependency updates, Look/usability pass, Widget health, Code review + docs.
**Why:** user chose all four optional checks at setup; the triggers (`recurring-cadence`) come from `/home/anatoly/projects/claude_setup/docs/working-agreements.md`.
**How to apply:** table in `docs/ROADMAP.md`, log in `docs/progress/recurring.md`.
Earlier rule (2026-11-17): after about every 3 tasks the check with the oldest date.

## Decision pages open in the browser (2026-11-17)
*When a decision page (`docs/design/<code>/questions.html`) is ready, open it automatically with `xdg-open <path>` (detached) before asking.*
**Why:** user found the HTML page much easier to answer from and asked for it to open on its own next time.
**How to apply:** main session (or designer agent) runs `setsid xdg-open <path> >/dev/null 2>&1 &` right after writing it, then asks in chat.

## Bar look preferences (2026-11-17)
*Icons must be specific and descriptive per widget (top design criterion); every number fixed width (no jumps 1↔2 digits); bars at the bottom; the tray goes with the visible bar. A second thing of the same kind (another disk) never gets a copy of the whole widget: few characters, dim on a normal day, colour and words only in trouble (2026-12-25). Numbers on the bar use a scale the user already knows from the blocks beside them (0-100); technical units such as dB go into the tooltip (2026-12-27).*
**Why:** user's main pain was vague or missing icons (GPU had none); jumping widths and a top bar bother them; they asked for the tray to follow Win+i. On the second SSD: "just duplicating the same widget is not an option, it would take too much space and bring a lot of noise". On the chip volume in dB: "Should I get used to dbs?", then agreed to the plain number with dB in the tooltip.
**How to apply:** every bar design/build item checks glyph choice, padding and position; designers name the exact glyph and codepoint.

## Decision pages: a picture per proposal (2026-11-18)
*Every finding, fix and option on a decision page gets its own readable before/after image of the real bar (rendered, not hand-drawn where possible), one decision per section.*
**Why:** user found a text-heavy page with few mocks "hard to work with" and could not pick from it.
**How to apply:** designers render AFTER images (Xvfb + temporary config copies, see `docs/design/D5-bar-review/render/`), zoom small regions 2x, click to enlarge.

## Don't push back a request the user is waiting on (2026-11-18)
*A request the user already asked for and is waiting on keeps its place; new requests don't jump ahead of it without asking.*
**Why:** user had to remind twice about the tooltips after a new design request was put ahead of them.
**How to apply:** when re-ranking, a waited-on item stays first unless the user agrees; run independent new work alongside it instead.

## Tooltips mean hover (2026-11-18)
*"Tooltip" = text on mouse hover; a click-to-open popup does not count.*
**Why:** middle-click popups were built and the user still saw "no tooltips".
**How to apply:** check what an interaction word means on this desktop (i3bar has no hover) and say so before building a substitute.

## After /wrapup: queue, don't start (2026-11-18)
*Once the session is wrapped up, new requests are only added to the roadmap/backlog; no new agents are started.*
**Why:** user wanted a post-wrapup request scheduled, and an agent was launched instead.
**How to apply:** after `/wrapup`, write the item into "Queued next" (or backlog), commit, push as `/roadmap` says ([[batched-push]]), and say it is queued for the next session.

## Full file paths in replies (`full-paths`, communication; 2026-11-20)
*Every file mentioned to the user is given as a full absolute path.*
**Why:** user asked: "I always need full paths when you mention files".
**How to apply:** write `/home/anatoly/projects/custom_barista/docs/...`, never `docs/...` or a bare filename; ask agents for full paths in their reports.

## User action items page (`user-todo`, process; 2026-11-27)
*Everything waiting on the user is in `docs/USER_TODO.html`: numbered U-1, U-2, … with links and pictures where needed, refreshed regularly.*
**Why:** user asked for one page with their action items and for it to be refreshed as part of the process.
**How to apply:** add an item the moment something needs the user (decision page, token, file, post); move it to Done with the date when finished (numbers never reused); check it at `/roadmap` start and refresh at `/wrapup`; give its full path.

## Ask before using the user's accounts (`ask-accounts`, safety; 2026-11-27)
*Before calling the user's external accounts or CLIs (glab, gh, cloud CLIs) for anything beyond what they offered them for, ask first.*
**Why:** a `glab api projects?membership=true` lookup (to find project ids) listed projects the user did not expect this account to reach.
**How to apply:** state the exact command and what it reads, wait for an OK; prefer letting the user pick ids/paths themselves.

## Stay in scope (`scope`, workflow; 2026-11-27)
*This project is the i3 status bar. Account security, work-employer access and PC hardening belong to the setup session/roadmap, not here.*
**Why:** user: "you can forget about distribusion, not your scope".
**How to apply:** hand such findings to the setup session (SendMessage) and drop them from this roadmap, USER_TODO and progress notes.

## anatolii update steps stay in USER_TODO (`anatolii-update`, process; 2026-11-27)
*`docs/USER_TODO.html` always carries the "Always: update the bar for anatolii" section (sudo -iu anatolii, git pull, install.sh --no-restart, i3 restart in their session).*
**Why:** user asked to "have it in the user_todo always".
**How to apply:** never move it to Done; update it when install steps or anatolii-specific rules change.

## Intake is not a start (`intake-not-start`, workflow; 2026-11-29, changed 2026-12-20)
*The user's own ideas and requests start immediately as items; only a limit in their words ("later", "after X", "just note", "plan only") keeps one recorded but unstarted. Items from other roadmaps, analyses or agents only record until `/roadmap` or the user's go (an empty lane beats this).*
**Why:** user 2026-12-20: "don't wait for my go when it's about my ideas" (source: `/home/anatoly/projects/claude_setup/docs/working-agreements.md`).
**How to apply:** write the item, rank it first, start it in the same turn; a limited one: write, show 1-3 lines, stop. After `/wrapup` always only queue. Running agents keep going. [[challenge-ideas]]

## The user's ideas are challenged before they are built (`challenge-ideas`, workflow; 2026-12-22)
*An idea of the user about how something should work gets a design first; then two different strong agents, neither the designer, try to break it; only what survives is built.*
**Why:** user 2026-12-22 (in sprecher): "my ideas are just ideas, challenge them before implementing, at least twice in differen smart agents" (source: `/home/anatoly/projects/claude_setup/docs/working-agreements.md`).
**How to apply:** challengers are `researcher` and `bar-designer` instances other than the one that wrote the design, one of them from the idea alone; show the user the strongest objection. Bug reports, plain requests and small obvious wishes start as before. [[intake-not-start]]

## A process change is swept everywhere (`rule-change-sweep`, workflow; 2026-12-20)
*When the user changes how the agent works, the same turn updates every place that states that rule.*
**Why:** so no file contradicts it (source: `/home/anatoly/projects/claude_setup/docs/working-agreements.md`).
**How to apply:** run `~/.claude/bin/rule-sweep <old-rule words>`, fix every hit here, queue skill-template, pack and other-project changes as one item, name the files changed; done when no hit states the old rule.

## Every agent commit is reviewed by an agent (`review-by-agent`, workflow; 2026-12-27, default, not asked here)
*A commit is reviewed by an agent that did not write it, never by the main session, which reads the changed-file list, the check and the verdict, then ticks.*
**Why:** user 2026-12-27 in claude_setup: "everything should go through an agentic review, it just shouldn't be the main agent who reviews" (source: `/home/anatoly/projects/claude_setup/docs/working-agreements.md`).
**How to apply:** `code-reviewer` for code, `bar-designer` in review mode for specs; small commits share a brief; first report line `verdict: accept` or `verdict: fix <numbers>`. A commit without a verdict stays unticked. [[specialists]]

## No wipe without a list (`wipe-list`, safety; 2026-12-27, default, not asked here)
*Before anything of the user's is deleted, dropped or overwritten (files, folders, disks, databases, tables, typed text, generated cards the user worked on): show the list of what is in it first, keep a copy for 14 days, and say where it lies and when it may go. Not a general backup duty; build output, caches and temp files that can be regenerated are exempt.*
**Why:** user 2026-12-11: "loosing data is the greatest sin possible we can do by the way" (source: `/home/anatoly/projects/claude_setup/docs/working-agreements.md`).
**How to apply:** a to-do with a wipe command holds the list in the same item (`class="wipe-list"`), else `user-todo-caps` refuses it.

## Used before done, pretty pages, one number for a top goal (`done-used`, `pretty-pages`, `goal-number`; 2026-12-27, default, not asked here)
*`done-used`: "built" = tests pass; what the user can see or use, and any script or hook, is done only when an agent ran the real program on real data and says what it saw (here: the live bar).*
*`pretty-pages`: every page the user opens has the shared look (`~/.claude/bin/page-look apply FILE`, then `check`). `goal-number`: a top goal the user names gets a `Goal:` line with one number; none is set here.*
**Why:** the user's rules in claude_setup, copied by roadmap-init v66-v68 (source: `/home/anatoly/projects/claude_setup/docs/working-agreements.md`).

## Say what was done, in plain words (`say-what-was-done`, communication; 2026-12-27, user's pick, SETUP-V77 Q2)
*What the user reads says what was done and what it means, in plain words.*
A commit hash only where they check something with it, a file only where they open it (agent reports to the main session, the roadmap and the notes keep hashes); a question says what happens today and what each answer changes. A page they are asked to read is written for them ([[pretty-pages]]) and its offered answers are clickable.
**Why:** pages and reports are written for the reader (roadmap-init v77).
**How to apply:** replies, USER_TODO text and decision pages; `~/.claude/bin/page-look` by hand or with a template, `md2html` only for reference pages.

## Setup upgrades (`setup-upgrades`, setup; 2026-12-25)
*Template rules this project does not take; `/roadmap-init check` does not offer them again. User 2026-12-25: "upgrade apply all recommended".*
- 2026-12-25 v64 docs/USER_TODO.html, .claude/commands/wrapup.md: kept "done items move to Done with the date" (`user-todo`) over the template's "delete done items".
- 2026-12-25 v64 .claude/commands/roadmap.md: kept "deploy without confirmation, builders deploy their own item" (`deploy-freely`) over the template's "a deploy is an agent item like a push".
- 2026-12-25 v64 docs/USER_TODO.html: test device stays off (the bar runs on this PC only).
- 2026-12-27 v73 .claude/commands/roadmap.md: kept "one I already wait on keeps its place" (2026-11-18) and "after `/wrapup` always only queue" (2026-11-18), which the template no longer states (default, not asked).
- 2026-12-27 v73 .claude/commands/wrapup.md, docs/USER_TODO.html: kept the Done list (`user-todo`) again (default, not asked).
- 2026-12-27 v73 .claude/commands/roadmap.md: kept `deploy-freely` over "A deploy likewise" (a deploy as an agent item like a push) (default, not asked).
- 2026-12-27 v73 .claude/agents/code-reviewer.md: kept "returns findings in its report, the main session writes the note" over the template's "writes the report note" (it has no write tools; default, not asked).
