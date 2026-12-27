<!-- roadmap-init v74 -->
# Backlog

Open work items that are not next. **Not read at session start**: `/roadmap` reads only docs/ROADMAP.md; this file is opened when "Queued next" there runs empty, at an intake of new requests, and by `/wrapup`, which moves the next lane target + 3 items into "Queued next". New items (follow-ups, proposals, ideas) are added here, under the fitting section, unless they are next. Done items never stay here: they go to `docs/roadmap-archive/` at wrapup.

Work items are checkboxes (`1. [ ]`): what, where, done condition, `→ agent-name`. The status line shows their count as "+N backlog".
Holds are per item: `hold: <reason>` on the item's line (or a hold word in its section heading); every other open item may start on a free lane. Hold only the step that waits; split the rest off as its own item. `~/.claude/bin/backlog-free docs/BACKLOG.md` lists them.

_(empty: add new items here)_

## Bar blocks




## Incoming (other roadmaps)

Lines tagged `[msg <id>]` from `~/.claude/bin/roadmap-msg inbox` (intake only; `/roadmap` ranks them).

_(P1 mailbox adoption moved to roadmap queue 2026-12-11; other incoming messages queued there too)_
