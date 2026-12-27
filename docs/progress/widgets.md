# Widgets progress

## Fix GPU widget (2026-11-17)
- Cause confirmed: `nvidia-smi --query-gpu=temperature.gpu,memory.used` now prints `34.82, 462`; `strconv.Atoi` failed.
- Fix: pure `parseGpuStats` (ParseFloat, rounds, errors on `[N/A]`/wrong field count) + table test `nvidia/nvidia_test.go`.
- Errors now show a dim short reason: `GPU n/a` (no nvidia-smi), `GPU smi` (non-zero exit), `GPU parse`.
- Smoke: bar shows temp + `462 MiB`. Deployed.
- Note: smoke run needs a live stdin (`(sleep 6) | timeout 6 binary`), piping `head` gives `panic: EOF` in main.go:77.

## Click paths via home dir (2026-11-17)
- `clipboard` and `ltime` hardcoded `/home/anatolii/scripts/…`; now `utils.Script(name)` (`os.UserHomeDir()` + `filepath.Join`, relative `scripts/<name>` fallback on error, no panic). No other `anatolii` in Go code.
- Table test `utils/utils_test.go`. Build/vet/test green, smoke 0 ERR, deployed.

## Trial width bugs (2026-11-17)
- clip.sh: K sizes now <=5 chars (`99.9K`, `200K`, rolls to `1.0M` at >=999.5K after rounding). ccusage.sh: K/M unit chosen after rounding (999950 -> `1.0M`).
- test.sh: trap/mktemp order fixed, `$cj` quoted, failed ccwidth no longer counts as pass; added clip width rows (204800, 102300, 1048000, 1048575) and cc rows (999950, 200000). 28 pass.
- `gofmt -w kbdlayout/mods.go mem/mem.go`.

## Multi-GPU csv (2026-11-17)

`gpu.sh` and `nvidia.parseGpuStats` use only the first csv line when nvidia-smi prints several. Tests: `gpu_multi` fixture + `gpu3` row in test.sh; two-line row in `nvidia_test.go`. Not reproducible on this one-GPU machine beyond fixtures.

## Remove barista clipboard widget (2026-11-17)
Deleted `clipboard/`, its import and `Get()` in main.go; README module line and backlog "Clipboard polling" dropped. `utils.Script` kept (ltime). i3status-rust clip block untouched.

## 2026-11-18 DP-2 gap freq→mem
- Problem: freq.sh padded up to 6 trailing spaces (assumed 6 two-digit buckets) and mem eng(w:3) added a leading pad, a 6+ space gap on bar-small.
- Fix: freq.sh pad = int(cpus/10) - present two-digit counts (cpu count is constant, so width stays fixed; 32 threads: max 3, now 0-3 spaces); mem `w:3`→`w:2` (avail < 100 GB). test.sh freq rows lose trailing pad (fixtures have few cpus). 38/38 pass, both bars run clean, deployed.
- Caveat: a host with >=100 GB available would show 3 digits (width +1).

## Block explanations (2026-11-18)
Middle click on every block runs `scripts/explain.sh <name>` (names: kbd load temp freq mem disk io gpu net wifi battery sound ccusage clip time) -> detached `yad --mouse --undecorated --timeout 8` popup with an OK button. Middle button was unused on all blocks. `EXPLAIN_DRY=1` prints the text (used by test.sh: every name in config.toml known, <=6 lines, every block has one). Thresholds in the texts are copied from config.toml/scripts; update explain.sh when they change.

## S1 sound block off ALSA (2026-11-18)
- `driver = "alsa"` -> `"pulseaudio"` (PipeWire-pulse, follows default sink). Reason: alsa driver ran `alsactl monitor` per bar, holding card 3 open and blocking HDA codec reconfig. After deploy `pgrep -a alsactl` is empty.
- Old "first frame 0.0%" still occurs: 10 startup frames show the 0% icon, all within ~30 ms of start, then the real volume. Accepted, no hack. explain.sh text unchanged (still accurate). test.sh 54/54, both bars clean.

## U1 Claude usage block built (2026-11-18)
- `scripts/claude-usage.sh` replaces ccusage.sh (spec option A); `claude-rl-tap.sh` + install.sh step 3b insert one marked line after `input=$(cat)` in ~/.claude/bin/claude-statusline (backup `.bak-u1`, rerun adds nothing); `claude-prices.json`; ccusage.sh and cc_*.json removed; explain text, gen-compact pattern, test.sh rows u1-u17 (87/87 pass, no network).
- Live: one real OAuth call succeeded during verification (56%, gate next_at = +180 s); bar shows `56% 117.0M $66.3 cache 96% 0h28m`, run time 0.16 s. After crop: `docs/design/U1-usage-block/img/after.png` (bar is at the bottom of DP-0). No before crop (old script needed npx, 30 s).
- Deviations: none in behaviour; test rows u17 (explain) and u18 (compact) are the existing explain/compact checks plus the renamed pattern; install.sh also warns on missing flock/curl. Acceptance 6 (ccusage comparison) not done.

## U1b 7-day limit mark (2026-11-18)
- `claude-usage.sh`: new field `w` (seven_day pct from the newest of tap/API cache; ignored when its resets_at passed). Mark `7d NN%` as the last 6-char slot (spaces when <= 70 or unknown), yellow > 70, red > 90 (hex = theme warning/critical); block state Critical when 7d > 90 (not when Idle). API cache now also stores seven_day from the same response (no extra calls). Block width 33 -> 40.
- explain.sh text updated; test.sh rows u18-u21 (70, 71, 91, expired), u16 width loop includes w values; 98/98 pass. Deployed; bars show no errors.

## D5-P4 clipboard block removed (2026-11-18)
- Removed clip block + clipboard icon from config.toml, scripts/clip.sh, its fixtures (targets_*, data_*), test rows clip11-15 and width loop, explain.sh `clip` case; install.sh/README drop xclip and clipboard_menu.sh (xclip used nowhere else). Usage block untouched.

## D5-R regrouping built (2026-11-18)
- Built per docs/design/D5-bar-review/spec-regroup.md: config.toml reordered (14 blocks, 7 merge_with_next), gen-compact.sh awk drops the merge flag before a dropped group end (compact.toml: 5 flags), claude-usage.sh 7d mark always shown (dim up to 70), explain.sh ccusage text, test.sh u1/u12/u18 edits + u22/u23 + groups/compact rows.
- test.sh pass=94 fail=0; both configs smoke clean; deployed with install.sh --yes; middle-click on a merged block raises no error (all 14 blocks keep their explain click).
- After crops: docs/design/D5-bar-review/img/live-after-dp0.png, live-after-dp2.png. Awaiting bar-designer review.

## U1d per-part colours (2026-11-18)
- claude-usage.sh: block state always Idle; 5h %, cache %, 7d coloured by own value via pango spans (5h >70 yellow >90 red; cache >=90 green, 70-89 yellow, <70 red; 7d dim/yellow/red). Hex read from config.toml `[theme.overrides]` (CU_CONFIG override, fallback same scheme). Stale 5h stays dim; widths unchanged.
- test.sh: u1-u23 states now Idle, new u24-u27 (boundaries 70/71/90/91, cache 69/70/89/90, 7d 92 Idle, config hex match); explain.sh text updated. pass=107 fail=0, deployed.

## U1c first-run placeholder (2026-11-20)
- claude-usage.sh: when no tap/API window exists and local logs have 0 tokens, prints a dim `cc …` padded to the normal text width (measured from a render at runtime, 40 chars). With local usage but no window it still shows tokens with `?%`.
- explain.sh ccusage text: "cc … = waiting for first data" (kept to 6 lines). test.sh u28 (empty temp cache dir: text, Idle, dim, width = normal). pass=171 fail=0, deployed; both bars no errors, real block shows real data.

## R1 reboot-needed block (2026-11-27)
- scripts/reboot-needed.sh (custom block after gpu, interval 60, hide_when_empty, both bars): kernel modules dir gone -> Critical "reboot: kernel old->new" (pacman -Q linux, fallback modules dir listing); BOOT_PKGS upgraded/installed in pacman.log after /proc/stat btime -> Warning "reboot"; rule 3 built too: SESSION_PKGS after i3 process start (now - ps etimes) -> Info (dim) "relogin". Lists at the top of the script. `list` arg prints packages with versions: hover (explain.sh `reboot`, keys.toml) and left click (notify-send).
- Log stamps are compared as local time to the second (DST edge ignored). Icon `reboot` (md-restart) in config.toml.
- test.sh rb1-rb6 (fixtures testdata/reboot, env UNAME_R/MODULES_DIR/PACMAN_LOG/BTIME/SESSION_START/INSTALLED_KVER). pass=185 fail=0. Live: kernel case shown on both bars. Needs bar-designer review not required (no spec); not rebooted.

## R1a reboot click + popup (2026-11-27)
- config.toml: notify-send left click removed (no notification daemon; hover only); compact.toml regenerated. README updated.
- reboot-needed.sh `list`: `collapse()` groups packages by family (name minus last -segment, base package joins its siblings) and equal version: `linux-firmware (14 pkgs) old→new`, `→` like the bar text; capped at LIST_MAX (default 8) lines with `+N more`. explain.sh drops `head -3` and the click line; test.sh explain line limit is 11 for reboot (legend 3 + list 8).
- test.sh rb5 (collapse, 3 firmware in fixture) and rb7 (cap). pass=189 fail=0; live popup shows kernel, linux-firmware (14 pkgs), nvidia-open, pipewire. Deployed; both bars clean.

## DISK2 (b) second SSD on the bar (2026-12-25)
- done: option A with I/O over both disks, per docs/design/DISK2-second-ssd/spec.md: scripts/disk2.sh, scripts/disk-io.sh (replaces disk_iostats), config.toml, gen-compact rules, hover keys (disk/io read fresh), tests t1-t17 (scripts/testdata/disk2/, plus mi_nodisk and df_root). pass=324 fail=0; deployed, acceptance checks 1-5 ok (screenshots tmp/disk2/); needs bar-designer review. took ~10 min (box 20)
- why: option switch stays in normal() of scripts/disk2.sh and the disk list in scripts/disk-io.sh. The 0.40.1 facts (hide_when_empty on json text, icon field, hidden blocks skipped before merge_with_next) checked in the source.
- tried-failed: check 4's 2 GB write on / takes 0.5 s, so a single screenshot can miss it; took one every 0.6 s.
- next: bar-designer review (DISK2 c).

## DISK2 (b2) fill bars next to each disk's number (2026-12-25)
- done: applied docs/design/DISK2-second-ssd/ac.patch (native `$used.bar` on /, `bar()` in scripts/disk2.sh, tests t18-t19); compact.toml unchanged; pass=334 fail=0; deployed, spec acceptance checks 1-6 ok (tmp/disk2/ac-*.png); needs bar-designer review. took ~5 min (box 10)
- why: the bar's `max_value` in config.toml is used + avail bytes of / in digits and must follow the size of / (change it when / is resized or moved).
- tried-failed: none.
- next: bar-designer review (DISK2 c).
- DISK2 (c) review fix (2026-12-25): done: scripts/disk2.sh `list` gives df 0.8 s per disk (2 s otherwise), test.sh t16-hang; why: hover-daemon.py gives up at 2 s; tried-failed: none; next: nothing. took ~3 min (box 5)

## HOVER-EXIT hover-tee.py loses the exit code (2026-12-27)
- done: scripts/hover-tee.py ends with flush + `os._exit(rc)`; test.sh row h4b (stdin held open, child exits 7; old code: 134 abort). Reproduced 5/5 before the fix. took ~5 min (box 5)
- why: at interpreter shutdown the daemon stdin thread holds the buffered stdin lock (`_enter_buffered_busy` abort). stdout is written with os.write, so only stderr needs a flush.
- tried-failed: none. The 2026-12-26 SIGSEGV dumps are another bug (`python -I -`, crash in libpipewire via gi), not hover-tee.
- next: nothing.

## HOVER-LIVE runner and reboot tooltips (2026-12-27)
- done: scripts/hover-daemon.py `text()` reads `runner` and `reboot` on every hover and keeps 11 lines for them (6 for the rest); an explain.sh timeout is logged, shows no popup and is not cached. Rows h19 in scripts/hover/test_hover.py (each fails without its fix or key). explain.sh takes 17 ms (runner), 35 ms (reboot); an 11-line popup is 284 px high, up to 1043 px wide. took ~5 min (box 5)
- why: both print live lists; explain.sh may run its list script for 5 s, the daemon waits 2 s.
- tried-failed: mutation runs on a copy read a stale `__pycache__` of hover-daemon.py (same size, same second); rerun with PYTHONDONTWRITEBYTECODE=1.
- next: nothing.

## HOVER-EXIT2 hover-tee.py aborts on broken or closed streams (2026-12-27)
- done: scripts/hover-tee.py: every exit after the child starts goes through `os._exit`; on an error (broken stdout) the traceback goes to stderr, the child gets TERM, KILL after 1 s, exit 1; closed stderr is replaced by /dev/null. scripts/test.sh rows h4c, h4d (old tee: 134 in both) and the i7 5 % limit / too-big rows (mutants `*2`, `(sz - mv)`, `*18`, `*25` fail); pass=367 fail=0. took ~9 min (box 5)
- why: with `sys.stderr` None, `print(file=None)` writes into the bar's stdout, so it is replaced at start rather than only guarding the flush.
- tried-failed: none.
- next: nothing.

## 2026-12-27 CHIP-VOL: sound chip Master level after the volume

- done: `scripts/chip-vol.sh`, block after `sound` (both configs), hover key, README, rows c1-c17 with `scripts/testdata/chip/amixer` (2a9d7d0); I/O hover no longer says "both disks" above "IO ERR" (af8ce34); deployed, live check: -12 then -9 on both bars, level back at 75, verify-audio-desktop ok; crops `tmp/chip-vol/`. took ~8 min (box 10).
- why: spec `docs/design/CHIP-VOL/spec.md`; hover line 3 is "Not for USB or HDMI sound." (line out / headphones untested). RTMIN+8 does not end an i3status-rs 0.40.1 without a signal 8 block (tried on a separate instance).
- tried-failed: none
- next: bar-designer and code-reviewer review; wheel and hover popup on a real bar not tried (user was at the machine).

## 2026-12-27 CHIP-VOL2: review follow-ups and 0-100 in the bar

- done: left click raises at most 16 raw steps and stops at 75, one raising click a second (muted low chip: same rule, unmutes at most 12 dB above its stored level); no notch above 75 and no raising click when the time can't be stored or read back; time taken on arrival; hover lines, 3 lines on error, `info` reads with 1 s; `install.sh` checks amixer; SC2155. By the user's decision the bar shows 0-100 (75 = `86`), dB only in the hover text. Spec adapted, rows c18-c24.
- why: without the 1 s rule a few fast clicks undo the 12 dB limit before a step is heard. Mutation run: the rules removed in it failed their own rows, but not every new rule was covered (corrected after the code review): no row tested the absolute-difference rule; c25 does now, see the next entry.
- tried-failed: a test row with the lock file linked to `/dev/full` never ended (`read` on endless zeros); `/dev/null` instead. A first mutation harness lacked `miss()` and reported nothing.
- next: bar-designer and code-reviewer review; wheel, click and popup on a real bar not tried.

## 2026-12-27 CHIP-VOL2 review fixes

- done: rows c25 (stored time 0.5 s ahead: stays 75; 9000 s ahead: 79; spec requirement 9 already asked for both). A late event keeps the newer stored time when that is under 1 s ahead, rows c26 (ups 83, clicks 39 for arrivals at 1000, 2000, 1100, 2150 ms; before: 87 and 55). Row c27: clock set back 0.9 s, the guard opens again. Hover text: "once a second" on the click line, the "If low" advice on its own line (6 lines, the popup's limit; c17 checks it). Spec adapted. Deployed; both live bars show ` 86` as before. Took ~14 min (box 11).
- why: the kept time is always under 1 s ahead, so after a clock set back the guard is shut for 2 s at most; a bigger jump back counts as long ago. Mutations on a copy, chip rows only: signed difference fails c25 (far); a future time always allowed fails c25 (0.5 s), c26, c27; keep-newer removed fails c26; any future time kept fails c25 (far); read-back removed fails c22; 1 s rule removed fails c9, c10, c19-c21, c23, c26; hover wording removed fails c17.
- tried-failed: none in the script; the first mutation harness had a syntax error and was fixed.
- next: code-reviewer on this commit; wheel, click and popup on a real bar not tried.

### 2026-12-27 16:13 real try on DP-0: works, all six steps as in the spec

- done: real xdotool events on the block, start value and ceiling raw 79 (the level found; probably one notch by the user at 15:37, not proven). Level delay / bar delay in s, one run:

| step | raw level | bar DP-0 | level / bar follows |
|---|---|---|---|
| 1 hover (shot after 2.5 s) | 79 | popup with all 6 lines, none wrapped, `Now 91 of 100 (-6 dB), on.` | - |
| 2 notch down | 79 -> 75 | grey 86 | 0.11 / 0.26 |
| 3 notch up | 75 -> 79 | yellow 91 | 0.11 / 0.21 |
| 4 left click | 79 -> 75 | grey 86 | 0.10 / 0.21 |
| 5 left click at 75 | 75 | grey 86 | no change |
| 6 notch up | 75 -> 79 | yellow 91 | 0.11 / 0.20 |

  End: raw 79, switch on, pointer back, both bars yellow 91 without an error block. One xdotool notch = one step. Delays, raw levels, switch and "pointer back" come from the script's output, saved in `tmp/chip-vol/try-output.txt` (untracked). took ~14 min over all attempts (box 21).
- why: the level ends at 79 on purpose (the user's own setting), although the spec's acceptance check 4 says it ends at 75. Not tried with real events: raising click from below 75; fast scroll up (guard); muted state and unmute by click; wheel, click and popup on DP-2 (that bar was only looked at). Rows c3, c9, c10, c13, c15, c18-c20 cover the script's part of the first three with the fake amixer.
- tried-failed: 15:40 level not 75, then user active (46 s idle): nothing sent. 16:09 the script's x position was wrong: pointer and one notch down landed on the date block (no wheel action there), level stayed 79; position corrected to x 5910, run again after 120 s idle.
- next: none for the real try; `tmp/chip-vol/try.py` (untracked) repeats it while the level is 79.

## CHIP-HOVER-WORDS (2026-12-27)

- done: the last hover line of the chip block is now "If the level is low, turn the normal volume down before raising it." (`scripts/chip-vol.sh`, `docs/design/CHIP-VOL/spec.md`, row c17), commit 1897a81, deployed. `scripts/explain.sh chipvol` on the real mixer printed the 6 lines with the new one. Both live bars screenshotted: grey 86, no error block. DP-2 try of hover, wheel and click left out: user active (idle 3 to 24 s), no event sent; level raw 75 before and after, switch on. took ~5 min (box 15).
- why: `tmp/chip-vol/try-dp2.py` (untracked) is ready: start raw 75, never above it; hover, notch down, notch up, notch down, left click (raises 71 to 75), left click at 75. Pointer x 2135 y 1583 and the window ids are from this bar start: check them on a fresh screenshot after any restart.
- tried-failed: two runs of the script stopped at its idle check (24 s, 12 s).
- next: with the user idle 120 s or more and the level at raw 75, run `python3 tmp/chip-vol/try-dp2.py` and look at `tmp/chip-vol/try2-hover.png` and `try2-step*.png`.
