# CHIP-VOL: the sound chip's own level, second number after the volume

User (2026-12-27, quoted by the setup project): "what about the volume slice for alsa in the i3 bar? Is it possible to add?", "yes, send a message about the chip volume". Wanted: on both bars, scroll changes it, easy to tell from the normal volume.

Re-checked by reading on 2026-12-27: `Master Playback Volume` 0..87, 0.75 dB per step, 75 = -9.00 dB; one `amixer -c Generic_1 sget Master` returns level, range and switch in about 2 ms; `/proc/asound/Generic_1` exists only while the card does; missing card or control = exit 1. Why it matters: in November Master sat at 7 (-60 dB) unseen while the normal volume was pushed to 212 % (`/home/anatoly/projects/setup/docs/progress/audio.md`, "Gain staging").

## 1. Options

Today: `docs/design/CHIP-VOL/img/dp0-today.png`, `docs/design/CHIP-VOL/img/dp2-today.png`.

| | Look | Verdict |
|---|---|---|
| **A** dB, amplifier icon | `󰀰  -9` (`docs/design/CHIP-VOL/img/dp0-normal.png`, DP-2: `docs/design/CHIP-VOL/img/dp2-normal.png`) | **recommended, build this**: a minus sign can't be read as a second volume percent, and dB is what this control really is (0 = full, lower = quieter) |
| B percent | `󰀰  86%` (`docs/design/CHIP-VOL/img/dp0-b-percent.png`) | against: `100%  86%` reads as two volumes, and 86 % sounds like "nearly full" for a number that means -9 dB. Raw `75` has the same problem and no meaning |
| C dB, chip icon | `󰘚  -9` (`docs/design/CHIP-VOL/img/dp0-c-chipicon.png`) | against: the memory block already has a chip-like icon, and a chip says nothing about sound |

"Show it only when it is not 75" is not built: the user asked for the level in general; dim on a normal day gives the same calm.

## 2. Requirements: look

1. New script `scripts/chip-vol.sh`; new block directly after `sound`, before `time`, in `config.toml`. `sound` gets `merge_with_next = true`, the new block does not (it ends the group). `compact.toml` comes from `scripts/gen-compact.sh`, which needs no change: nothing in the block depends on the monitor.
2. Text = `<span foreground='DIM'>` U+F0030 (nf-md-amplifier) `</span>`, one space, a 3-cell field. No leading or trailing space in the json: the block's default format adds one on each side. Always the same width, about 90 px; DP-2 keeps about 580 px free, DP-0 about 600 px. `DIM` = `info_fg` read from `config.toml` as in `scripts/monitor-ddc.sh` (fallback `#777777`).
3. Field: dB as a whole number, `printf %3s`: with raw level `v`, `n = (6525 - 75*v + 50) / 100` (integer division), shown as `-n`, or `0` when n = 0. So 75 -> ` -9`, 74 -> `-10`, 76 -> ` -8`, 7 -> `-60`, 0 -> `-65`, 87 -> `  0`. ` -9` appears only at exactly 75.
4. The icon stays dim in every state; the json `state` colours the field:

| # | condition | field | state | image |
|---|---|---|---|---|
| S1 normal | level 75, switch on | ` -9` | `Info` (dim) | `docs/design/CHIP-VOL/img/dp0-normal.png` |
| S2 not normal | any other level, switch on | dB | `Warning` (yellow) | `docs/design/CHIP-VOL/img/dp0-low.png`, `docs/design/CHIP-VOL/img/dp0-above.png` |
| S3 muted | switch off, any level | `MUT` | `Warning` | `docs/design/CHIP-VOL/img/dp0-mute.png` |
| S4 error | card present, but amixer is missing, fails, takes over 2 s or prints something unreadable | `ERR` | `Critical` (red) | `docs/design/CHIP-VOL/img/dp0-err.png` |
| S5 other machine | no `/proc/asound/Generic_1`; or amixer says `Unable to find simple control`; or the range is not `0 - 87` (another codec under the same card name) | json `{"text":""}` | none | `docs/design/CHIP-VOL/img/dp0-hidden.png` |

5. Do **not** set `hide_when_empty`. With it, S5 also removes the separator line before the date (seen in a render), because `sound` is merged into the hidden block. Without it, S5 is a 2-cell blank and the line stays.

## 3. Requirements: behaviour

6. Read: one call, `LC_ALL=C timeout 2 "$amixer" -c Generic_1 sget Master`; parse `Limits: Playback 0 - 87` and `Playback <v> [..%] [..dB] [on|off]`. Test the card directory first and don't call amixer without it. No state file for the level, no cache, no background worker, never `alsactl monitor`, never a process that stays (S1 in `docs/roadmap-archive/2026-11.md`: an open card blocks the codec setup).
7. Refresh: `interval = 5`, `signal = 8` (7 is monitor-ddc). An outside change shows within 5 s. After its own write the script runs `pkill -u "$UID" -RTMIN+8 -x i3status-rs`, so the other bar follows at once.
8. Scroll: 4 raw steps = 3 dB per notch, so the shown number moves by exactly 3 from normal. A step that would cross 75 lands on 75 (73 up -> 75, 77 down -> 75). Limits 0 and 87. No write when the value does not change. While muted, scroll changes the level and the field stays `MUT`.
9. **Loudness guard.** From below, scrolling up stops at 75. At 75 or above, an up notch counts only if the previous up notch (counted or not) was 1000 ms ago or more. One fast flick from normal or above therefore gains one notch (3 dB) at most; the top (87, 0 dB) is three separate slow notches above normal. Down is never held back. A last-notch time in the future (clock set back) counts as long ago.
10. Scroll handling runs under `flock -w 1` on `chip-vol.lock` in the state directory: read the level, compute, write; for `up` also store the time in ms in that file, on every up notch. No lock within 1 s: drop the notch. Every notch of a fast scroll counts, because each one reads the real level under the lock. State directory: `$XDG_RUNTIME_DIR/custom_barista`, else `/tmp/custom_barista-$UID`, with the ownership check of `scripts/monitor-ddc.sh`. Time: `${EPOCHREALTIME/[.,]/}` / 1000 (the separator can be a comma).
11. Write: `timeout 2 "$amixer" -q -c Generic_1 cset name='Master Playback Volume' <n>`, output to /dev/null. A failed write needs no state: the next render shows the real level.
12. Left click (`normal`): under the same lock, level 75 first, then `cset name='Master Playback Switch' on`; if the level write fails, don't switch on. Always writes both.
13. Right and middle click: nothing. The chip's mute gets no button, because a forgotten mute is the trouble this block is there to show; the normal volume next to it already has one.
14. In S4 and S5, scroll and click write nothing. The script always exits 0 with one json line for the render.
15. Overrides for tests: `CHIP_AMIXER`, `CHIP_CARD_DIR`, `CHIP_STATE_DIR`, `CHIP_NOW_MS`, `CHIP_SIGNAL=0`, `CHIP_CONFIG`.

```toml
[[block]]
block = "custom"
command = "~/projects/custom_barista/scripts/chip-vol.sh"
json = true
interval = 5
signal = 8
[[block.click]]
button = "up"
cmd = "~/projects/custom_barista/scripts/chip-vol.sh up"
update = true
[[block.click]]
button = "down"
cmd = "~/projects/custom_barista/scripts/chip-vol.sh down"
update = true
[[block.click]]
button = "left"
cmd = "~/projects/custom_barista/scripts/chip-vol.sh normal"
update = true
```

## 4. Requirements: hover text

16. `scripts/hover/keys.toml`: `block = "custom"`, `command = "chip-vol.sh"`, `key = "chipvol"`. `scripts/explain.sh`: `chipvol)` prints `timeout 5 chip-vol.sh info`, the way the `ddc-` keys do. `scripts/hover-daemon.py`: add `chipvol` to the keys re-read on every popup (now `"disk", "io", "runner", "reboot"`). `info` prints:

```
Sound chip level (ALC1220 Master), dB below full. Not the normal volume.
Now -9 dB (75 of 87), on. Normal: -9 dB, grey; anything else is yellow.
Works on line out and headphones, not on USB or HDMI sound.
Scroll: 3 dB per notch; a fast scroll up stops near normal.
Left click: back to -9 dB and unmuted. Quiet before? Lower the normal volume first.
```
Line 2 when muted: `Now muted (level -9 dB, 75 of 87). Normal: ...`. S4: line 2 is `amixer failed: level unknown.` S5: the single line `No ALC1220 sound chip on this machine.`

## 5. Tests (`scripts/test.sh`, fake amixer in `scripts/testdata/chip/amixer`)

The fake keeps level and switch in files, logs its arguments, answers `sget Master` in the real format and `cset`, and can be told to fail, to sleep, or to report another range. The test helper always sets `CHIP_AMIXER`, `CHIP_CARD_DIR` and `CHIP_SIGNAL=0`, so no row can reach the real mixer.

| id | setup | expect |
|---|---|---|
| c1 | level 75, on | U+F0030, field ` -9`, `Info` |
| c2 | 74, 76, 7, 0, 87 | `-10`, ` -8`, `-60`, `-65`, `  0`, all `Warning` |
| c3 | 75 and off | `MUT`, `Warning` |
| c4 | fake exits 1; prints rubbish; sleeps 5 s; `CHIP_AMIXER=/nonexistent` | `ERR`, `Critical`, each within 3 s, exit 0 |
| c5 | no card directory; `Unable to find simple control`; range 0 - 64 | `{"text":""}`; without the card directory the fake's log is empty |
| c6 | c1-c4 | visible text has the same length in all |
| c7 | down from 75, 77, 2, 0 | 71, 75, 0, 0 (no `cset` for the last) |
| c8 | up from 71, 73, 7 | 75, 75, 11 |
| c9 | from 63, 10 x up, `CHIP_NOW_MS` +50 each | ends at 75 |
| c10 | from 75, last up long ago, 10 x up, +50 ms each | ends at 79 |
| c11 | from 75, 5 x up, +1000 ms each | 79, 83, 87, 87, 87 |
| c12 | from 75, 5 x down started in parallel | 55 (no notch lost) |
| c13 | `normal` from 7 and off; again with the level write failing | 75 and on, level written before switch; second case: no switch write |
| c14 | up, down, normal in the c4 and c5 cases | no `cset` in the log |
| c15 | off, down from 75 | level 71, still off, `MUT` |
| c16 | both config files | one `command` with `chip-vol.sh` each, directly after `sound`; no `hide_when_empty` in it; signal 8 used by no other block |
| c17 | `explain.sh chipvol`; hover key lookup | 5 lines with `75 of 87`; both files map to `chipvol`; the text is read again on every popup |

Existing row to change: "D5-R groups" merge flags 10 -> 11 (DP-0) and 7 -> 8 (DP-2). `README.md`: one line for the script next to `monitor-ddc.sh`, and `amixer` (alsa-utils) in the runtime deps.

## 6. Acceptance

1. `bash scripts/test.sh` is green and `scripts/gen-compact.sh` is in sync.
2. After `./install.sh`, crops of both real bars match `docs/design/CHIP-VOL/img/dp0-normal.png` and `docs/design/CHIP-VOL/img/dp2-normal.png`: icon is no box, number grey, separator line before the date still there.
3. **Live check** (the only real write; it goes 3 dB quieter for a few seconds, never louder). Go on only if the first line prints 75:
```sh
cd /home/anatoly/projects/custom_barista; g() { amixer -c Generic_1 cget name='Master Playback Volume' | sed -n 's/^  : values=//p'; }
g; trap "amixer -q -c Generic_1 cset name='Master Playback Volume' 75" EXIT
scripts/chip-vol.sh down; g; sleep 1; import -window root /tmp/chip.png; scripts/chip-vol.sh up; g   # 75, 71, 75; picture: yellow -12 on both bars
/home/anatoly/projects/setup/bin/verify-audio-desktop   # ok, Master 75
```
4. `used:` line from the builder: one real wheel notch down and one up over the number on a bar, and the hover popup read once; the level ends at 75.

## 7. Defaults picked (all reversible by one constant or line; no question for the user)

dB instead of percent; amplifier icon; always shown, dim at 75; yellow for muted, not red; 3 dB per notch; the 1 s loudness guard; left click = back to normal, right click = nothing; 5 s polling.
