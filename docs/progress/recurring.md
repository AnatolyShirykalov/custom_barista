# Recurring checks log

Dated notes from each recurring check (see the "Recurring checks" table in `docs/ROADMAP.md`).

## 2026-11-17 — Context diet (set up)

Disabled for this project in `.claude/settings.local.json` (personal): claude.ai Gmail, Google Calendar and Google Drive connectors (`deniedMcpServers`); skills docx, pptx, xlsx, pdf, google-workspace, morning, concerts, import-memory, deep-research (`skillOverrides: off`). Reason: unrelated to a Go i3 status bar. Re-enable by deleting the entries.
Kept: Claude Docs connector, web/image design skills, Chrome browser tools.
To confirm: run `/context` in the next session — whether project `skillOverrides` hides user/plugin skills and whether denied connectors drop out of the tool list.

## 2026-11-17 — Git hygiene

- Repo had no `.gitignore`; added one (binary `/custom_barista`, `/log/`, `*.log`, `*.bak*`, `*.test`, `.env*`, `*.swp`, `.claude/settings.local.json`, coverage/profiles).
- Nothing tracked needed removal: no binaries, logs, dumps, env files or keys (weather API key is passed as a parameter, not stored). Largest tracked: `i3status-rust/scripts/testdata/data_2m` (2 MB, used by test.sh clip15; kept, could be generated at test time instead), fonts (128/100 KB), PNGs all under 32 KB.
- No `git rm --cached` needed.

## 2026-11-17 — Code review + docs (3de417f..6b97023)

Checks: `go build/vet/test ./...` ok; `i3status-rust/scripts/test.sh` 22/22; shellcheck -S warning clean. Edge cases probed with scratch fixtures.

| Sev | Where | Problem | Fix |
|---|---|---|---|
| medium | clipboard/clipboard.go:64, ltime/ltime.go:21 | d6eceaa changed click paths to `/home/anatolii/scripts/…`; this user's scripts are in `/home/anatoly/scripts` -> clicks do nothing | `os.UserHomeDir()`; confirm intent with user |
| low | i3status-rust/scripts/clip.sh:13 | `%4.1fK` gives `200.0K`, `1023.4K` (6-7 chars, pad 5): width jumps | `%3.0fK` at >=100K, test row |
| low | i3status-rust/scripts/ccusage.sh:28 | 999950-999999 tokens -> `1000.0K` (7 chars) | choose unit after rounding |
| low | i3status-rust/scripts/test.sh:37 | ccwidth loop increments pass also on failure | else-branch |
| low | i3status-rust/scripts/test.sh:4,34 | temp dir made before trap; `$cj` unquoted in trap | trap right after mktemp |
| low | gpu.sh:5, nvidia/nvidia.go:44 | multi-GPU (several csv lines) -> ERR | first line only |
| low | nvidia/nvidia.go:56 | reason mapping untested | extract + table test |
| docs | README.md:78-104 | trial deps missing: jq, xclip, npx, nvidia-smi, xdotool, pavucontrol | add list |
| docs | CLAUDE.md:7 | "go test once tests exist" stale; no i3status-rust mention | add: tree, test.sh check, theme overrides mirror scheme, freq palette hex is the one exception (freq.sh:8, freq/freq.go:23) |
| info | docs/BACKLOG.md "Unused modules" | weather/music already deleted, item stale | mark done (Backlog tidy) |

No findings: barcycle.sh (derives state from real modes; concurrent presses compute the same target, benign), config.toml colors match `main.go` scheme, ccusage pinned and polled every 60 s, README module list matches `main.go` order, go.mod/go.sum tidy.

## 2026-11-17 — Look/usability pass (i3status-rust trial bars)

Screenshots (scratch, untracked): bar-rs on DP-0 (3840x34 at y=2126) and bar-rs-small on DP-2 (2560x34 at y=1566), 4 shots over 12 s; barista once for reference. Bar state restored to barista.

| Check | Result |
|---|---|
| Glyphs | all render (material-nf + PragmataPro), no tofu |
| Stable widths | status left edge fixed at x=816 (DP-0) / x=521 (DP-2) in all 4 shots |
| DP-2 fit | compact bar uses ~2040 of 2560 px, ~500 px free, no truncation |
| Colors | overrides match scheme; load 73/43 on 32 cores and temp 76° red correctly; ccusage green; freq palette is the agreed exception |
| Order | kbd, load, temp, freq, mem, disk, io, gpu, net, vol, ccusage, clip, time: CPU group then memory/storage then net/audio, sensible |

Findings → `docs/BACKLOG.md` Design (5): no tray on rs bars (barista tray with Telegram/Zoom disappears), only time icons dimmed, pad gap between icon and value (freq/ccusage/clip), disk io numbers unlabeled, mixed GiB/GB/MiB units.

## 2026-11-17 — Backlog tidy

Kept 12 (4 rs design items; 8 barista-only items regrouped under "barista (only if we keep it)"), merged 0, dropped 4.
Dropped: "gofmt" (`gofmt -l .` clean), "ccusage polling" (pinned, 60 s), "Implement bar design audit option(s)" and "Bar design audit" (superseded by the 2026-11-17 look pass, whose findings are the rs Design items). All kept items have an agent and a done condition (some older items state the fix only; wording kept).

## 2026-11-18 — Agent roster (after switch to i3status-rust)

Evidence: agent mentions in progress/roadmap/archive: widget-builder 27, bar-designer 7, chore 6, dep-updater 3 (never run), researcher 2, agent-curator 2, code-reviewer/repo-janitor/context-auditor 1 each, general-purpose 1. No `.claude/bin/agent-usage`. Go bar removed (205704b, 38468cb).

| Agent | Change | Why |
|---|---|---|
| widget-builder | rewritten for rs: native blocks first, custom scripts, gen-compact, test.sh rows, `i3status-rs $PWD/config.toml` smoke, `./install.sh --yes` deploy; name kept | most-used agent; keeping the name avoids a next-session load gap for item 9 and backlog refs |
| dep-updater | repurposed: i3status-rs version vs release, changelog breaking keys, script deps; `model: sonnet`; never installs packages | go.mod/barista.run gone; survey is mechanical |
| bar-designer | description/prompt: blocks, bottom-bar crops per monitor, `[theme.overrides]`, config.toml snippets | Go/pango/top-bar assumptions |
| code-reviewer | shell-script checks, test.sh, shellcheck, compact.toml sync | no Go to review |
| others | unchanged (no Go assumptions) | |

Recurring table: Dependency updates and Widget health rewritten for rs; Widget health moves to `chore` (mechanical run, failures → backlog for widget-builder); Code review says "README block list".

## Widget health 2026-11-18
test.sh pass=87 fail=0. Smoke config.toml and compact.toml (6 s): no ERR/not found/error. All blocks show plausible data: kbd US, load, temp 60-71C, cpu, mem 85GB, disk 595GB, io, gpu 33C/1.1GB (nvidia-smi 0%, 33.22C, 1013MiB matches), net, sound 100% (pactl 100%, pulseaudio driver ok), claude-usage 57% $69.1 cache 96%, clip, clock. hwmon0-9 present; no battery supply, block hidden. No failures, no backlog items.

## Dependency updates 2026-11-20
i3status-rs installed 0.40.1-2 = latest upstream release 0.40.1 (08 Nov; checked via GitHub releases page, gh unauthenticated). No upgrade, no breaking changes to grep. Script deps present: jq, xclip, yad, nvidia-smi (34.56C, 907MiB, format as parsed), xdotool, node, python3 with Xlib and gi (Gtk 3.0, Pango). test.sh pass=107 fail=0. No backlog items.

## 2026-11-20 — Code review + docs (6b97023..a623aab)

Checks: `scripts/test.sh` pass=163 fail=0; `compact.toml` in sync with `gen-compact.sh -`; shellcheck -S warning: claude-usage.sh:53, test.sh:105, hover-run.sh:8 (SC2174). Focus: T1 hover (tee, core, daemon, supervisor, install/barsconf, rows h1-h16), U1d, D5-R. Findings are backlog items (Bar blocks).

| Sev | Where | Problem |
|---|---|---|
| medium | install.sh:78, barsconf.sh:13, install.sh:84 | HOVER=0 lost at the next Win+i; daemon still started and reads stale status files |
| low | hover-tee.py:73 | bare `[` line tapped as invalid status.json (verified) |
| low | hover-run.sh:12-15 | --replace kills a stale pid's group without checking it |
| low | hover-run.sh:8, hover-tee.py:30, hover-daemon.py:16 | shared /tmp fallback dir |
| low | hover-run.sh | no test rows (backoff, give-up, --replace) |
| low | hover-daemon.py:46 | `conf["font"]` KeyError aborts rediscover |
| low | claude-usage.sh:53, test.sh:105 | shellcheck SC2034/SC1007 |
| docs | README.md:9,23; CLAUDE.md:5 | ccusage.sh/npx stale; hover, HOVER=0, python deps, explain.sh missing |

No findings: U1d per-part colours (read from `[theme.overrides]`, padding before markup, width constant), D5-R gen-compact merge rule (drop chains handled), hover state machine and layout (rows h5-h14 against live captures), hover-tee short-write loop and pdeathsig. Last reviewed commit: a623aab.

## Git hygiene 2026-11-20
- 193 tracked files; no logs, caches, .pyc, secrets, .env, or large binaries tracked (largest 44 KB PNG). `__pycache__`, `log/`, `settings.local.json` correctly ignored.
- `.gitignore`: added `*.pyc`, `node_modules/`, `coverage/`, `*.core`. Nothing needed `git rm --cached`.
- Doubtful (listed in BACKLOG): duplicate `f5-p4-dp0/dp2.png` in D5-bar-review. Design images kept.

## Look/usability pass 2026-11-20
Screenshots of both bars + 8 hover popups (DP-0 load, net, usage, clock; DP-2 freq, gpu, sound, clock); crops in `docs/design/look-2026-11-20/`. Pointer parked at 3000,800 afterwards.
- Widths: 32 samples over 32 s per bar, every block's plain-text length constant (DP-0 13 pieces, DP-2 10). No jitter.
- Colours: status line uses only `#777777` (dim-icon), the theme good/degraded/bad and the freq palette (agreed exception). Usage parts green/dim as specified.
- Glyphs: all Material icons render on both bars, no tofu; tray icons fine.
- Popups: readable, dark box with grey border, placed above the block; at the right edges (DP-0 clock next to tray, DP-2 clock at the monitor edge) they are clamped inside the screen.
- Fixed: usage popup line 5 was ~105 chars (popup ~1180 px wide); reflowed to 6 lines of at most 75 chars (`scripts/explain.sh`), freq text "colors" → "colours" for one spelling. test.sh pass=171 fail=0; deployed with `./install.sh --yes`, re-shot.
- Backlog: one unreproduced miss of the first DP-0 load popup ("Hover: first popup missed once", widget-builder).

## Widget health 2026-11-22
- `bash scripts/test.sh`: pass=176 fail=0.
- Smoke 6 s each: config.toml (57 lines), compact.toml (48), hover-tee DP-0 (57) and DP-2 (48) as in bars.conf: 0 matches for ERR / not found / error.
- Real data in every block: load, temp 47-50 C, usage parts, mem 95GB, disk 686GB, disk I/O, nvidia-smi 38 C 0.5GB, net with IP, claude usage, kbd US, pulse 70%, date/time. compact has the same minus disk, I/O, IP, claude usage (as designed).
- Live: two hover-tee wrappers + two i3status-rs (DP-0, DP-2) and hover-daemon running.
- Note: the last JSON line of each smoke is cut by timeout (jq parse error on it only); not a bar bug.
- No failures, nothing added to BACKLOG.

## Backlog tidy 2026-11-22
- BACKLOG.md has 0 items (nothing stale, nothing to merge); hover fix 58750f0 and config.local move 60bc4a6 left no entries.
- `f5-p4-dp0.png` and `f5-p4-dp2.png` were byte-identical (cmp): kept one as `docs/design/D5-bar-review/img/f5-p4.png`, `git rm` the other; questions.html references (2) updated.

## Agent roster 2026-11-22
- Evidence since 2026-11-18: widget-builder (spike, builds, docs, config.local move, hover diagnosis) fine; chore (widget health, backlog tidy) fine; code-reviewer could not write its note; no item lacked a specialist. No add/split/retire.
- code-reviewer: has no Write/Edit tools, so its prompt now says to return findings in the report and let the main session write the note, table date and commit (was told to write recurring.md, which it cannot).
- widget-builder: added the rule that install.sh's i3 lines go to `~/.config/i3/config.local` via `scripts/i3block.sh` and `~/.i3/config` (setup repo) is never edited. No other agent file mentions `~/.i3/config`.

## Context diet 2026-11-22

context-auditor (read-only): baseline first-turn context 48.6k-50.0k tokens. Offered: easel, Claude Docs, claude-in-chrome, stale Go allow rules, 14 web-design skills, roadmap-init, caveman, gopls-lsp. User picked: disable claude-in-chrome (`deniedMcpServers` + `permissions.deny mcp__claude-in-chrome`), remove `Bash(go get/doc:*)` allow rules, disable `gopls-lsp@claude-plugins-official` (`enabledPlugins`). Kept: easel, Claude Docs, design skills, roadmap-init, caveman. Applied in `.claude/settings.local.json` (untracked); takes effect next session.

## Code review + docs 2026-11-27

code-reviewer (read-only) on 60bc4a6..47ffa41: test.sh 176/0, shellcheck info/style only, compact.toml in sync. Findings (→ queued item I2): install.sh:71 dropped `$mod+i` duplicate check (i3 -C fails "Duplicate keybinding" when ~/.i3/config or old block has it); i3block.sh:12 BEGIN without END deletes rest of config.local; install.sh:107 i3block.sh failure masked inside `[ $(...) ]`; i3block.sh:18 dangling symlink mkdir wrong dir (`readlink -m`); test.sh:185 no rollback/duplicate/missing-END rows (add i5, i6); test_hover.py:109 rediscover() drain untested. hover-daemon drain logic sound. Agent files OK. Docs match: yes.

## Git hygiene 2026-11-27
- 199 tracked files; no logs, caches, .pyc, .env, backups, real secrets or large binaries (largest 44 KB PNG). Pattern scan for API keys/private keys: none. `creds*.json` under testdata/u1 hold fake tokens (TESTTOKEN-u1); `scripts/hover/keys.toml` is a block-to-key map.
- `git check-ignore` confirms `config.local.bak-*`, any `*.bak-*`, `.claude/settings.local.json`, `__pycache__`, `log/` are ignored. `scripts/testdata/reboot/` fixture (.keep) kept as intended.
- No .gitignore change or `git rm --cached` needed.

## Dependency updates 2026-11-27
- i3status-rs 0.40.1-2 installed = latest release v0.40.1 (2026-11-08); no changelog delta, no config changes needed. Smoke run: no ERR/not found/error.
- python-xlib 0.33-7: Display.pending_events/next_event present (hover drain OK).
- Deps present: jq, xclip, yad, nvidia-smi, xdotool, node, notify-send. nvidia-smi works with nvidia-open 620.73.04-2 (RTX 5070 Ti, temp/util read). pipewire 1.6.12.
- pacman.log format `[ts] [ALPM] upgraded linux (a -> b)` unchanged (reboot-needed.sh parses it); kernel 7.3.6 pending reboot as expected.
- test.sh: pass=188 fail=0. No edits to config/compact.toml.

## Look/usability pass 2026-11-27
- Screenshots of both bars (DP-0 full, DP-2 compact): all glyphs render (no tofu), widths stable (net/io/load `.eng(w:)`), dim icons + one accent per state hold; freq palette as agreed. Nothing else to change.
- reboot-needed block (no spec, built today): placement after gpu, before net is fine (system-health group, alert sits at its right edge). md-restart icon reads well. Critical red text "reboot: kernel 7.3.5→7.3.6" is 26 chars; fits on DP-2 (left half of the compact bar is empty), no shortening needed.
- Finding: left click `notify-send` is dead: no notification daemon on the session bus and none activatable (`notify-send` prints ServiceUnknown, exit 0, nothing shown).
- Finding: hover popup uses `list | head -3`, so it shows the kernel line, "Need reboot:" and 1 of 14 linux-firmware split packages; nvidia-open and the pipewire relogin are cut. The full list (19 lines) would be readable only after collapsing the firmware family.
- Both → backlog R1a (widget-builder). Hover for anatolii: not checkable from here (not logged in, home 0700); hover-daemon runs for anatoly only.

## Widget health 2026-11-27 (after system upgrade)
- test.sh pass=189 fail=0. Smoke config.toml and compact.toml (6 s): 0 ERR / not found / error lines; all blocks emit text (sound 80%, load, gpu 37° 1.1GB, cpu temp 51°, disk, mem, date, reboot, usage, net, kbd).
- nvidia-smi works (RTX 5070 Ti 36.9°C, driver 620.73.04); hwmon names unchanged (k10temp present, chip glob `k10temp-*` OK); pulse protocol OK via pipewire-pulse, wpctl works.
- Note (expected, not a bug): running pipewire/wirepluming still 1.6.11 (1.6.12 installed, applies after relogin); /lib/modules has only 7.3.6 while kernel 7.3.5 runs, so module loads fail until reboot; no block depends on that today. reboot block correctly shows 7.3.5→7.3.6.
- No failures, no backlog items.

## Agent roster 2026-11-27
- Evidence since 2026-11-22 (archive 2026-11.md): widget-builder 23 items, chore 8, bar-designer 5, others 1-2; no item needed general-purpose, none failed or ran out of context. No add/split/retire.
- R1 (new reboot block) went to widget-builder without a designer step; the look pass then found a dead notify-send click and a truncated popup (R1a). widget-builder now reports "needs bar-designer review" for any new visible block, click or popup built without a spec (a post-build review, cheaper than requiring a spec first; R1's item already held the design rules).
- R1 shipped printing nothing under `json = true` ("Invalid JSON" after reboot, fixed cf3b6bd/R1b). widget-builder now requires `jq -e .` asserts in test.sh rows for every output path (normal, hidden/empty, ERR) of json custom blocks.

## Context diet 2026-11-27

Baseline first turn ~48.4k (was ~50k on 11-22). 6 candidates; user turned off (settings.local.json `skillOverrides`): anthropic-skills:chrome-browser, dataviz, artifact-capabilities, artifact-design, artifact-diagramming (~850 tok). Kept: computer-use/built-in-browser, Claude Docs connector, design/UI skills + tutorial-video, caveman plugin, roadmap-init. Confirm with `/context` next session.

## Backlog tidy 2026-11-27

Backlog still empty (only an empty "Bar blocks" heading): nothing to drop, merge or re-check. No changes besides the date.

## Code review 2026-11-27 (2)

Commits since 24d9c2d (cf3b6bd reboot fix OK; 777ed1c runner-queue.sh). Token handling OK (stdin `-H @-`), own-runner checks OK. Findings → G1f:
- high runner-queue.sh:82,85,198: lock in cache dir created only inside refresh; `flock -n` fails (66) when `~/.cache/custom_barista` missing → pending stuck at `+?`.
- medium :113,121: cache dir 755 / file 644 (umask 022) → other users can read job/project names. `umask 077`.
- medium :82,130: `timeout 20` < 10 projects × `--max-time 5` → refresh killed, respawned every tick.
- low :180 hover max+1 lines; :115-123 empty projects file → `/projects//jobs`; shellcheck SC1007/SC2034 (:73,110,152,153,156).
- medium test.sh:208: all rq tests NO_REFRESH=1; spawn/flock, cache mode, net/5xx paths untested (add api500 fixture).
- low README.md:9-16,31: no runner-queue.sh entry; deps miss ss, systemctl --user, xdg-open, ~/.config/custom_barista files.

## Code review 2026-11-28 (code-reviewer, 70a32d5..3f48b67)

Tests 257/0, compact.toml in sync, no unrequested DDC writes on normal paths. Findings → roadmap M1f (monitor-ddc.sh) and G1h (runner-queue.sh):
- medium monitor-ddc.sh:136-138,155: refresh grabbing worker.lock between scroll and worker start reverts the scroll. Skip codes with S[c]!=S[ac] in read_ok / respawn worker; d-row with pending state.
- medium monitor-ddc.sh:104-135,142: `locked resolve` holds state lock ≤25 s (xrandr+detect); scrolls with `flock -w 1` fail silently. Probe outside the lock.
- low monitor-ddc.sh:49-57: try_ts checked outside lock → two refresh/detect runs; re-check inside lock.
- low monitor-ddc.sh:152: standby clears bus+resolve_ts → detect every 30 s; pending werr may go to swapped monitor. Set resolve_ts, clear pending on bus change.
- medium runner-queue.sh:35-36,109: auto_scan journalctl timeout → partial/empty list replaces good one. mv only if non-empty/rc 0, own timeout, rq test.
- low shellcheck: monitor-ddc.sh SC1097 (`IFS==`), SC2034, SC1007; runner-queue.sh:151 SC2034 `src`.
- low README.md:33 deps miss ddcutil, i2c group/i2c-dev, xrandr, setsid; CLAUDE.md lacks monitor-ddc block; dim `#777777` hard-coded (monitor-ddc, runner-queue) instead of theme.
- low test.sh: no test for bus reset on vanished device, worker retry, hover `ddc-` re-read (add d20 + hover key test).

## 2026-11-28 Widget health
- test.sh pass=266 fail=0. Smoke config.toml (96 KB) and compact.toml (63 KB) 6 s: 0 matches for ERR/not found/error/Invalid.
- All blocks in config.toml show values (load, temp, procs, mem, disk, io, GPU 37° 1.4GB, net, runner-queue "0/4 +0", claude usage, kbd, bright 93, contrast 28, vol, date).
- nvidia-smi csv fields as expected; 10 hwmon names; pulse default sink present. monitor-ddc bright/contrast render from state file (read-only, no setvcp); runner-queue returns JSON.
- No failures; nothing queued.
- 2026-12-11: widget-builder.md frontmatter model: sonnet added (roadmap A1).
- 2026-12-11: P1 mailbox adoption: roadmap-msg/lease rule lines added to roadmap.md, wrapup.md, BACKLOG intro.
- 2026-12-11: P2 roadmap-stamp check bullet added to roadmap.md.
- 2026-12-11: P3 session options and Mode: away texts applied to roadmap.md, wrapup.md, ROADMAP header.
- 2026-12-11 P4 template rules W13-W18, W22, E17-E19, W25 applied (N1 push\/deploy clause and N3 skipped: project pushes and deploys itself, no permission bullet; U-1 moved to BACKLOG so user-todo-caps passes; Docs freshness row added, never run).
- 2026-12-11: P5 done: upstream-issue.md rendered to .html; U-1 restored to USER_TODO (You:/Why:/checked, stamped); md2html --check clean, user-todo-caps caps_ok true; no .md links in docs/design questions pages.

## 2026-12-11 Docs freshness
- CLAUDE.md: added install.sh statusline.d rl-tap conf (R2) and ddcutil detect serialise/cache (H14). working-agreements.md: 93 lines (cap 150), dangling [[one-at-a-time]] now [[parallel-ok]], recurring-checks row list updated; no history file needed; no conflicting rules found.
- roadmap.md 1904 words (cap 2100); user-todo-caps caps_ok true; no status words outside top comment; no decision pages open, none to link.

- 2026-12-11 Code review (5e14e20..156e063): 279 tests pass; 1 medium (detect failure hides block 300 s) + 6 low → roadmap H14b, R2b. Fine: fd 7 release, 600 files in 700 dir, DDC_NOW, install idempotent, wlog cap.

## 2026-12-11 Dependency updates
- i3status-rust 0.40.1-2 installed = latest release v0.40.1 (2026-11-08): no changelog diff, no breaking keys. No pending pacman upgrades for it or the deps.
- jq, xclip, yad, nvidia-smi, xdotool, node, ddcutil, flock present. Tests pass=285 fail=0; smoke of config.toml and compact.toml: no ERR/not found/error. No config change, no deploy needed.

## 2026-12-25 Setup upgrade to roadmap-init v64
- Commands, agents, roadmap, backlog and USER_TODO page brought from v0 to v64; new agents small-jobs, source-collector, lane-filler, backlog-merger (load next session). Agents now push under the `Push policy:` line. Kept project rules: `docs/working-agreements.md` section `setup-upgrades`. Not a roster check: row dates unchanged.

## Agent roster 2026-12-25

- **done**: reviewed all 13 agent files against `docs/working-agreements.md`, the v64 upgrade diff (5 of them, incl. researcher, also diffed against the roadmap-init templates); commit 4751e32. No add, split, merge or retire.

| Agent | Change | Why |
|---|---|---|
| bar-designer | before/after image per finding/option with the `docs/design/D5-bar-review/render/` method; opens the finished page with `xdg-open` | agreements of 2026-11-17/18 were missing from the file |
| bar-designer | exact glyph + codepoint, fixed-width numbers, bars at the bottom, tray with the visible bar; "tooltip" = hover | agreements "Bar look preferences", "Tooltips mean hover" were missing or partial |
| bar-designer | spec path `docs/design/<code>-<name>/spec.md` (was `<code>-<name>-spec.md`), page path to match; reports the USER_TODO line instead of writing it; `maim` dropped | matches D3, D4, G1, M1, T1, U1; old text contradicted its Common rules; `maim` is not installed |
| widget-builder | "tooltip" = hover; after a deploy verify both bars run i3status-rs without error blocks; `i3-msg restart` for config-only edits | agreements "Tooltips mean hover", `deploy-freely` |

- **why** (kept as is):
  - No `model:` line in agent-curator, bar-designer and code-reviewer is intended: `~/.claude/skills/roadmap-init/SKILL.md` gives judgement agents the session's default (now `opus` in `~/.claude/settings.json`). None of the three ever had one. A session started on another model changes their tier.
  - researcher `model: sonnet` is the template's value: sonnet for one quick question; the `/roadmap` command passes `model: opus` when it judges `source-collector` evidence.
  - The v64 upgrade removed only old Common-rules and report wording; no project-specific line was lost.
  - backlog-merger, lane-filler and source-collector have no or a shortened Common rules block; they match their templates.
  - The four new agents have no runs in this project's notes before today; judge them at the next roster check.
- **tried-failed**: per-agent context use for this project: no `.claude/bin/agent-usage`, and `~/.claude/bin/quality-report --by agent` was run without a project filter, so its numbers were not used as evidence.
- **next**: next roster check: did small-jobs, lane-filler and backlog-merger get used here (queue and backlog are empty now)?

Proposed backlog items: none.
Last run text for the "Agent roster" row: 2026-12-25

## Context diet 2026-12-25

done: read-only audit, no settings changed; took ~5 min (box 5).
why: baseline = first assistant usage of fresh main sessions. Token costs are estimates (listing chars / 4). Uses = tool_use calls in all 13 main + 123 subagent transcripts that exist for this project.
tried-failed: none.
next: main session asks the user which to apply (in .claude/settings.local.json unless shared), then checks /context.

Baseline: ~47.6k (053c632c, 2026-12-25). Trend: ~48.4k (11-27), 47.6k (11-28), 41.2k (12-11). The other 12-25 session shows 62.2k because its first message was ~50k chars (vs ~12k).

11-27 removals still hold (absent from today's listings): skillOverrides off (docx, pptx, xlsx, pdf, google-workspace, morning, concerts, import-memory, deep-research, chrome-browser, dataviz, artifact-capabilities/design/diagramming); Gmail/Calendar/Drive and claude-in-chrome denied; Go allow rules gone (allow []); gopls-lsp false in .claude/settings.local.json (still true in ~/.claude/settings.json). Nothing blocked by them seen (not searched for systematically).

### Candidates, ranked by cost
| # | item | ~tok | uses | why | setting (.claude/settings.local.json) |
|---|---|---|---|---|---|
| 1 | 13 design/image skills: brandkit, brutalist-skill, gpt-tasteskill, image-to-code-skill, imagegen-frontend-mobile/-web, minimalist-skill, redesign-skill, soft-skill, stitch-skill, taste-skill, -v1, -v2-experimental (+ output-skill, learning-page, tutorial-video: ~300 more) | 1450 (1750) | 0 | web/app design; this is an i3 bar. User kept them 11-27 | `skillOverrides: {"brandkit": "off", ...}` (names as listed; if ignored use the frontmatter name, e.g. "gpt-taste") |
| 2 | catch-all agents: web-fetch, claude-code-guide, Explore, Plan, general-purpose, claude, statusline-setup | 1170 | 0 | CLAUDE.md: project agents only | `permissions.deny: ["Agent(general-purpose)", "Agent(Explore)", ...]`; web-fetch denial effect on WebFetch not tested (WebFetch used 32) |
| 3 | claude-artifacts server (35 deferred tools + instructions) | 1170 | 0 | decision pages are local HTML | `permissions.deny: ["mcp__claude-artifacts"]` |
| 4 | caveman plugin (7 skills, 3 agents, per-turn hook) | 1000 | 0 skill/agent calls; hook active | only if the terse mode is not wanted; user kept 11-27 | `enabledPlugins: {"caveman@caveman": false}` |
| 5 | claude.ai Consensus (instructions, 23 tool names, 3 skills) | 890 | 0 | paper search, unrelated; see note | `deniedMcpServers: [{"serverName": "claude.ai Consensus"}]` |
| 6 | built-in skills: claude-approvals, schedule, loop, steward, ship-local, plugin-authoring, workflow-authoring, keybindings-help, eval-builder, claude-api, init | 800 | 0 | not part of this project's process | `skillOverrides: {"schedule": "off", ...}` |
| 7 | claude.ai Claude Docs + anthropic-skills:docs | 800 | 0 | repo docs are files; user kept connector 11-27 | `deniedMcpServers: [{"serverName": "claude.ai Claude Docs"}]`, `skillOverrides: {"anthropic-skills:docs": "off"}` |
| 8 | anthropic-skills computer-use, built-in-browser | 450 | 0 | user kept 11-27 | `skillOverrides: {"anthropic-skills:computer-use": "off", "anthropic-skills:built-in-browser": "off"}` |
| 9 | anthropic-skills android-/iphone-widget-builder | 420 | 0 | no phone widgets | `skillOverrides` off for both `anthropic-skills:*-widget-builder` |
| 10 | claude-platform docs server | 250 | 0 | no Claude API code here | `permissions.deny: ["mcp__plugin_claude-platform_docs"]` (not tested) |
| 11 | easel, claude-code-remote | 35 | 0 | negligible | `permissions.deny: ["mcp__easel", "mcp__claude-code-remote"]` |

Consensus and source-collector: .claude/agents/source-collector.md lists mcp__claude_ai_Consensus__search; denying the server removes that tool (the agent keeps WebSearch/WebFetch; no source-collector run in these transcripts). Middle option: keep the server, set the 3 `claude_ai_Consensus:*` skills off (~170 tok).

Keep: roadmap-init, roadmap, wrapup (used), code-review, simplify, security-review, run, update-config, fewer-permission-prompts, skill-creator, project agents, subagent-rows mod, deferred built-ins (~75 tok; WebSearch used 8).

## Git hygiene 2026-12-25
- done: classified all 265 tracked files (scripts + fixtures, config, docs/design incl. 118 PNGs, progress/archive, .claude agents/commands); largest 48 KB; no caches, dumps, .env, keys or real secrets (testdata/u1 tokens are fake). Commit f87df48: `!scripts/testdata/**/*.log` in .gitignore (tracked fixture scripts/testdata/reboot/pacman.log matched `*.log`). took ~3 min (box 5)
- why: docs/progress/access-audit-2026-11-27.md (mode 600) is not tracked, has no commit in any ref, and is excluded by .git/info/exclude, so nothing reached the public GitHub repo; its content was not read. That exclude is local to this clone, which is enough as the file exists only here; .gitignore left as is for it.
- tried-failed: `gh repo view` (gh not logged in); visibility taken from an unauthenticated GitHub API request (HTTP 200 = public).
- next: none
- Last run: 2026-12-25

## 2026-12-25 Widget health + Backlog tidy (chore)

- done: Widget health. `bash scripts/test.sh` pass=285 fail=0. Smoke config.toml and compact.toml (6 s, real machine): 0 `ERR`/`not found`/`error`. Real data seen for load, temperature (hwmon), freq (sysfs), memory, disk, GPU (31 C, 1.5GB), net, runner-queue (0/4 +0), Claude usage (config.toml), keyboard, brightness/contrast (ddc state read_err=0 on both), sound (70%), time. Battery, reboot-needed and one net block render nothing (no text to check). Both live bars run i3status-rs 0.40.1 (pids 184711 config, 184710 compact).
- done: upgrades since 2026-11-28 that a block could depend on: linux 7.3.6 -> 7.3.10, nvidia-open/nvidia-utils -> 620.85.02, wireplumber 0.5.19 -> 0.5.21, systemd 262.2 -> 263, nodejs -> 26.15.1. The list was filtered by package name (i3status-rust, ddcutil, jq, pipewire did not appear). No breakage seen.
- done: ddcutil journal since 2026-12-12: kernel log no ddcutil/i2c errors; no ddcutil/i3status coredumps. User journal: 302 ddcutil lines; outside 2026-12-25 19:35 only the informational `dpms_check_drm_asleep` line (at logins/resumes). At 2026-12-25 19:35 a burst of 268 lines with 21 `flock() for /dev/i2c-3|4 failed` (9 on i2c-3, 12 on i2c-4). Cause not determined; state files show read_err=0 afterwards.
- done: Backlog tidy. docs/BACKLOG.md has no items (the one `[ ]` match is the format text). Open decisions older than 14 days: U-1 only (asked 2026-11-17, 38 days; reworded 2026-12-25; default waits).
- why: read-only run, no fixes.
- tried-failed: first grep for error context exceeded ugrep's regex limit; repeated with plain counts.
- next: add the backlog line below; set "Last run" of Widget health and Backlog tidy to 2026-12-25. took ~3 min (box 5)
- main session: the 19:35 burst was not the bar. The journal shows `ddcutil --display 1|2 getvcp 10|12 --brief` from session-6.scope; scripts/monitor-ddc.sh only calls `--bus` and `detect --terse`. Who ran it was not found. No item queued.

## Look/usability pass 2026-12-25 (bar-designer)
- **done**: inspected 3 live screenshots of each bar (DP-0 full, DP-2 compact; bar strip only, zoomed 2.3-3x). Kept: `tmp/recurring/look-dp0.png`, `tmp/recurring/look-dp2.png`, `tmp/recurring/ddc-gap-before-after.png` (top = live, bottom = mock).
  - Glyphs: every visible icon renders on both bars, no tofu, including brightness (half-ray sun) and contrast (half disc), which are easy to tell apart.
  - Widths: 60 samples over ~42 s of both bars' status lines, all 29 pieces kept a constant character count.
  - Colors: dim icons and one accent per state hold (load and CPU temp yellow at the time, usage green); freq palette as agreed.
  - Runner idle look: grey `0/4  +0` on both bars, as decided (G1 Q1 A); reads as idle.
  - Brightness/contrast: values match the hover text of each bar's own monitor (DP-0 93/53, DP-2 35/30).
- **findings** (ready backlog lines):
  1. [obvious fix, small] Brightness/contrast spacing is uneven: `scripts/monitor-ddc.sh:54` puts a space on both sides of its text and the custom block's default format adds another pair. Measured on DP-0 and DP-2: number -> next icon is 37 px (brightness -> contrast) and 31 px (contrast -> volume), against 25 px before brightness and 21-25 px between other merged fields. Fix: drop the trailing space in the printf (`%s "` -> `%s"`), keep the leading one; expected gaps 25/25/19 px. The %3d slot stays, so width stays constant. Done when: `scripts/test.sh` rows d1, d1c, d2 (and any other row with the trailing space) expect the new text, test.sh has 0 fails, deployed, and crops of both bars show brightness -> contrast equal to US -> brightness. -> widget-builder
  2. [obvious fix, very small; low value] Runner hover text when idle ends in headers with nothing under them (`Running 0/4:` and `Pending 0 (API, 49s ago):`), which looks like a cut-off list. `scripts/runner-queue.sh` `list()`: print the colon only when job rows follow. Done when: idle `runner-queue.sh list` prints `Running 0/4` and `Pending 0 (API, … ago)` without a colon, headers with rows keep it, test.sh has 0 fails. -> widget-builder (same item as 1)
  - Taste choices for the user: none.
- **why**: 1 keeps one of the two extra spaces because removing both would make number -> next icon as tight as icon -> own number (13 px), so the pairs would blur together. The 2026-11-28 M1 review accepted the 6-character script text; it did not count the format's own two spaces, so this corrects that, not the Q1 decision.
- **tried-failed**: none.
- **not checked**: states not on screen (reboot, battery, Wi-Fi, runner running/pending/ERR, ddc stale/failed, MUT, 100%); hover popups on screen (text only read via `scripts/explain.sh`, pointer not moved).
- **next**: main session merges this note and queues findings 1+2 as one widget-builder item.

## 2026-12-27 Docs freshness (chore)

- **done** (took ~3 min, box 5):
  - CLAUDE.md vs code: second-disk clause was missing, added. Rest of the lines checked against scripts/, i3/bars.conf.tmpl, .claude/agents/: no other stale line found.
  - README.md: disk blocks were covered; added their `list` argument. Compact-bar drops match scripts/gen-compact.sh.
  - docs/working-agreements.md: 116 lines (limit 150); agent list and recurring-row list match; after-wrapup "push" now points to `/roadmap` and `batched-push`.
  - `/roadmap` command: 1990 words (limit 2100).
  - USER_TODO: caps check passes (caps_ok true), no edit. "Nothing waits on you right now." (docs/USER_TODO.html line 83) contains the status word "now": listed, not edited (brief: only if caps fail). U-1 is the only open item; decide_without_page empty.
  - rule-sweep (agreements after 2026-12-11: batched-push, bar look 2026-12-25 addition, intake-not-start, challenge-ideas, rule-change-sweep, setup-upgrades): 16/33/9/4/9/13 hits; none states an old rule in a file to fix (hits are the current rule, unrelated wording, the kept "Earlier rule", or skill templates/scripts).
  - Two user rules in tension, not resolved: `intake-not-start` / `/roadmap` "rank them first" vs "Don't push back a request the user is waiting on" (2026-11-18).
  - Left for SETUP-73: `wipe-list` line in CLAUDE.md, `review-by-agent`, page look, newer template text in .claude/ and the roadmap.
- **why**: minimal edits, no user rule changed in meaning.
- **tried-failed**: none.
- **next**: main session merges this note into docs/progress/recurring.md; rule tension settled by the /roadmap ranking line (new asks first, a waited-on one keeps its place). "Last run" text: 2026-12-27.

## 2026-12-27 Dependency updates
- **done**: i3status-rust 0.40.1-2 installed = Arch extra 0.40.1-2 = latest upstream release v0.40.1 (2026-11-08). No newer changelog, so no breaking keys; config.toml and compact.toml unchanged, no commit, no deploy. took ~4 min (box 5)
- Pending upgrades (`pacman -Qu`, `checkupdates`): none for i3status-rust or the listed script deps. Only related one: nvidia-open 620.85.02-4 -> 620.85.02-8 (kernel module, pkgrel only; nvidia-utils not listed). Not run; it comes with the usual `sudo pacman -Syu`.
- Deps: jq, xclip, yad, nvidia-smi, xdotool, node, ddcutil 3.0.2, flock present (`command -v`). `node` has no match in config.toml, scripts/*.{sh,py}, scripts/hover, install.sh: it could be dropped from the row's dep list.
- Formats: nvidia-smi csv still "39.90, 735" (float temperature, handled by scripts/gpu.sh; cf. testdata/gpu_ok). `ddcutil detect` cache matches testdata/ddc/detect.txt layout; DP-0 state holds parsed brightness/contrast with read_err=0.
- Tests: first run pass=335 fail=6 (disk i7 rows, another agent's edits in flight); re-run pass=341 fail=0. Smoke of config.toml: 0 lines with ERR/not found/error.
- Issue 2351: open, 0 comments, empty timeline (no linked PR), last update 2026-12-01; body names no cause. Unreleased master (v0.40.1...master) has no nvidia_gpu fix in its commit titles. The user's to-do (post the comment) still stands.
- **why**: read-only survey; nothing installed is broken.
- **tried-failed**: `sleep 60` before the re-run was blocked by the poll guard; re-ran without the wait.
- **next**: next check after the usual interval; on a release newer than v0.40.1, check whether nvidia_gpu parses floats and scripts/gpu.sh can be retired.
- Not checked: compact.toml smoke, live xclip/yad/xdotool behaviour, a fresh `ddcutil getvcp`.

## 2026-12-27 SETUP-73: roadmap setup v64 → v73 (agent-curator; an upgrade, not a full roster check)

- **done** (took ~4 min, box 10):
  - `.claude/commands/roadmap.md`, `.claude/commands/wrapup.md`: text of the v73 templates (review by an agent, "used" before "done", goal questions as text, `Goal:` line, videos only on request, recurring checks by trigger). `/roadmap` is 2,070 words (limit 2,100).
  - `.claude/agents/*.md`: test runs keep their exit code, `git add` for new files, `pretty-pages`; heavy-run line with memory cap (chore, code-reviewer, researcher, small-jobs, bar-designer, dep-updater, widget-builder); `done-used` (chore, small-jobs, widget-builder, dep-updater); verdict line (code-reviewer, bar-designer); context-auditor counts `tool_use` blocks. lane-filler and source-collector: stamp only.
  - `CLAUDE.md`: `wipe-list` line, recurring checks by trigger, quiet test run with exit code.
  - `docs/ROADMAP.md`: head, "How we work", "Runs when" column (dates unchanged). `docs/BACKLOG.md`: head.
  - `docs/USER_TODO.html`: comment rules `phone-qr` and `wipe-list`, library line, page look (CSS).
  - `docs/working-agreements.md`: `review-by-agent`, `wipe-list`, `done-used`, `pretty-pages`, `goal-number`; `recurring-checks` changed, its earlier rule kept.
- **why**: kept over the template (listed in `setup-upgrades`): a waited-on request keeps its place, after `/wrapup` only queue, the Done list, deploy freely, code-reviewer writes no files. The triggers of the four project rows are my choice. Specs go to `bar-designer`, everything else to `code-reviewer`: a bar-look designer is no judge of rule texts.
- **tried-failed**: none.
- **next**: left to the user: test device (off), a `Goal:` line (none set), other layout (unchanged). User-level tools in `~/.claude/bin` equal their templates. Agent and command changes load in the next session. This commit needs a review by `code-reviewer`. v74 came out at 14:04 during this run: only user-level tools changed (already installed), no project file; so `roadmap-stamp check` prints a v74 line until the files are stamped 74.
- **SETUP-76, v74 → v76** (same day, agent-curator; took ~3 min, box 5). **done**: v75 commit rule (a commit is a call of its own, after the check's exit code and the hunks were read) in the "Git" and "Put the detail" lines of the 11 agent files that commit or carry the Common rules, the commit lines of `.claude/agents/small-jobs.md` and `.claude/agents/backlog-merger.md`, and the commit bullet of `.claude/commands/roadmap.md`; stamps v76.
  **why** no more: the v76 lines (`.claude/agents/researcher.md` new items, parallel checks in the `docs/ROADMAP.md` table note) already said the same as the template, and v70-v72 were fully in; `.claude/commands/wrapup.md` and `docs/working-agreements.md` have no line against the new rule. No new `setup-upgrades` entry.
  **tried-failed**: none. **next**: review of this commit by `code-reviewer`; agent and command changes load in the next session.

## Code review 2026-12-27, range 156e063..ec3fa9b (33 commits)

Reviewed on an exported copy of ec3fa9b: `scripts/test.sh` pass=335 fail=0; `compact.toml` in sync with `scripts/gen-compact.sh`; shellcheck shows no error-level problem in the reviewed scripts (two warnings in `scripts/disk-io.sh`: SC1007 line 24, SC2174 line 50, both harmless).
Verdict: no high-severity bug. The disk blocks behave as specified; one medium bug in the hover daemon, older than the range.

### Findings (path:line: severity: problem. fix.)

1. scripts/hover-daemon.py:350: medium, reproduced: only `ddc-*`, `disk`, `io` are read fresh. `runner` and `reboot` also print live lists, but their text is cached until explain.sh's mtime changes or the daemon restarts, so the runner tooltip keeps showing the jobs of the first hover. Older than the range (commits 3d0a3b4 and b887d87 touched its neighbours). Fix: add `runner`, `reboot` to the live keys.
2. scripts/hover-daemon.py:352: medium, reproduced: every text is cut to 6 lines, but runner and reboot are specified at up to 11 (3 legend lines + 8). At most 3 list lines are seen and the "+N more" line is lost. Older than the range (ef80755). Fix: allow 11 lines for these two keys.
3. scripts/disk2.sh:21: low, reproduced with a fake df that ignores TERM: `timeout 2` waits for df to exit (block took 6.0 s for a 6 s df; `explain.sh disk` 5.0 s, over the daemon's 2 s limit, so no tooltip). With a df stuck in the kernel, "data2 ERR" would never appear and the block would keep its last value (this part only read). A df that dies on TERM is fine: 2.0 s, list 1.6 s. No pile-up seen: each run waits for its df. Unlikely on local ext4. `timeout -k` does not help against a process stuck in the kernel. Fix: `read -t 2` from a process substitution (measured: returns after 2.0 s), plus a guard against starting another df while one is stuck.
4. scripts/disk-io.sh:51: low, reproduced: when the state file cannot be written, the block shows "R 0.0kB W 0.0kB" forever, as if idle. Fix: show "IO ERR" when the write fails.
5. scripts/disk-io.sh:50: low, read only: without XDG_RUNTIME_DIR the state goes to the shared /tmp/custom_barista with no ownership check; scripts/monitor-ddc.sh:22 has one (`[ -O "$dir" ]`). Fix: same check.
6. scripts/monitor-ddc.sh:142 (d730f44): low, reproduced: a detect that keeps failing is repeated every 30 s instead of every 300 s (10 runs against 1 in 300 s of simulated time, old version compared), each up to 15 s, and the block shows a grey " --" instead of being hidden. Retrying is per spec; the rate is not stated there, and the comment at line 57 still says 300 s. Fix: back off after repeated failures, or correct the comment.
7. Missing tests: low, reproduced by mutation; each change below left `scripts/test.sh` at 335/0:
   - scripts/disk-io.sh:27, "same device counted once" removed (spec rule)
   - scripts/disk-io.sh:15, btrfs branch (major 0) disabled (spec rule)
   - scripts/disk2.sh:17, normal-mode df limit 2 s changed to 20 s (spec D3 "takes over 2 s"; only list mode is tested)
   - scripts/hover-daemon.py:350, `disk`/`io` no longer read fresh (spec "Tooltip and click")

### Probed and fine

- Disk absent, noauto, not mounted, read-only, emergency_ro, empty df answer: right text and state (tests t6-t9).
- disk-io: first sample, counters going down, swapped dm numbers, clock set back, gap over 30 s, corrupt state file: 0.0kB for that tick, valid JSON, no huge value. Same device mounted twice counts once; btrfs source works (both by hand).
- Live run on this machine: both disks and tooltip correct.
- gen-compact.sh: disk2 in trouble mode, memory not merged onto gpu. Hover keys resolve for every block of both configs.
- runner-queue.sh colon rule, install.sh i2c check and whitespace guard: read, and their test rows pass.
- README block list matches the custom blocks in config.toml. No disk_iostats/dm-0 text left outside docs/design, progress notes and the archive.
- .claude agent/command text and design docs: only searched for stale references, not reviewed line by line.
