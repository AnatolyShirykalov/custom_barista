# Backlog

Open work items that are not next. **Not read at session start**: `/roadmap` reads only docs/ROADMAP.md; this file is opened when "Queued next" there runs empty, at an intake of new requests, and by `/wrapup`, which moves the next 5-10 items into "Queued next". New items (follow-ups, proposals, ideas) are added here, under the fitting section, unless they are next. Done items never stay here: they go to `docs/roadmap-archive/` at wrapup.

Work items are checkboxes (`1. [ ]`): what, where, done condition, `→ agent-name`. The status line shows their count as "+N backlog".

_(empty: add new items here)_

## Bar blocks




### Incoming (other roadmaps)

1. [ ] P1 mailbox adoption (rollout from claude_setup, 2026-11-29): copy the four rule lines "Other roadmaps", "Right after the Background checks run `~/.claude/bin/roadmap-msg inbox`", "A `roadmap-msg: new for <project>` line" and "Shared resources ... `~/.claude/bin/lease`" from `~/.claude/skills/roadmap-init/templates/roadmap.md` into `.claude/commands/roadmap.md`, the inbox line from `templates/wrapup.md` into `.claude/commands/wrapup.md`, and a backlog section "Incoming (other roadmaps)" (text in `templates/BACKLOG.md`). Done when `grep -c roadmap-msg .claude/commands/roadmap.md .claude/commands/wrapup.md` is 2 or more in each file and `~/.claude/bin/roadmap-msg inbox` runs from this project. → builder
