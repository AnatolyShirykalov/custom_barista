# DISK2 second SSD on the bar: spec (bar-designer, 2026-12-25)

User (2026-12-25): "The bar should show something about it. Right now only the main disk is there. [...] just duplicating the same widget is not an option, it would take too much space and bring a lot of noise".
Build **option A** with **I/O over both disks** now; the user may switch later on `docs/design/DISK2-second-ssd/questions.html` (section "Switching"). Mocks: `docs/design/DISK2-second-ssd/img/`.

## Checked facts

| Fact | Evidence |
|---|---|
| `/data2`: 1.97 TB, 1.67 TB free, 16 % used; `/`: 1.97 TB, 659 GB free, 65 % | `df -B1 / /data2`. The bar counts GB = 10^9 bytes, so it shows 659GB where `df -h` says 615G |
| `/data2` holds the Docker data (`"data-root": "/data2/docker"`) | `/etc/docker/daemon.json` |
| `disk_space` on an unmounted `/data2` would show the free space of `/` without any error | the block calls `statvfs(path)`; an unmounted mount point belongs to `/` |
| `disk_iostats` with `device = "dm-0"` follows the number, not the disk: if the numbers swap it silently shows `/data2` | source v0.40.1: reads `/sys/class/block/<name>/stat` |
| ext4 on recent kernels can go read-only after an error without the `ro` flag: it shows `emergency_ro` or `shutdown` in the mount's super options | kernel source `fs/ext4/super.c`; not reproduced here |
| `merge_with_next` before a hidden block glues onto the next visible block | i3status-rust `src/protocol.rs` skips hidden blocks first |
| hover texts are cached for good unless the key starts with `ddc-`, and cut to 6 lines | `scripts/hover-daemon.py`, `text()` |
| `anatolii` (uid 1001) is a user of this same machine | `getent passwd`; he sees the same `/data2` numbers, which is right |

## Options (question 1: what a normal day looks like)

Trouble looks almost the same in every option: the block grows a name and a colour. They differ on a good day.

| | Normal day, DP-0 | Added on DP-0, normal day | Added on compact, normal day | Nearly full, DP-0 | Strongest reason against |
|---|---|---|---|---|---|
| **A second number (recommended)** | dim free space right after the main one, no icon: `659GB 1.7TB` (`img/a-normal.png`) | 6 characters (72 px) | 0 | `data2 180GB` yellow or red (`img/a-low.png`) | 1.7TB hardly ever changes: six characters that say the same thing every day |
| B icon only | dim md-harddisk_plus U+F104B (`img/b-normal.png`) | about 2.5 characters (30 px) | 0 | icon + `data2 180GB` (`img/b-low.png`) | says "a second disk exists", not how much room it has; needs a hover for the one useful fact |
| C two fill bars, main and second disk | `▆▂` dim (`img/c-normal.png`) | 3 characters (36 px) | 0 | second bar coloured + `data2 180GB` (`img/c-low.png`) | the two bars melt into one L shape at bar size and need learning |

Why not "silent until trouble": the user asked to see something. A, B and C all show the disk on a good day on DP-0. The compact bar is silent until trouble, because it does not show the main disk either.
Tooltip and click are the same in A, B and C (below).

## Question 2: what R/W covers

| | Look | Reason against |
|---|---|---|
| **Both disks added up (recommended)** | same place, same width: `R 512MB W 498MB` (`img/io-both.png`) | the number alone does not say which disk is busy (the tooltip does) |
| Main disk only | `R 512MB W 0.0kB` during the same copy (`img/io-main.png`) | Docker and big copies on `/data2` stay invisible: the bar says "idle" while the SSD is busy |

`/data2` busy with I/O therefore adds 0 characters and no colour; it shows in the R/W figure.

## Elements (option A)

| Element | Where | Value | Width | Colour |
|---|---|---|---|---|
| main disk (`disk_space` on `/`) | DP-0 | unchanged, yellow at 100 GB, red at 30 GB | unchanged | unchanged |
| second disk, normal | DP-0, between main disk and I/O, same group | free space (`df` "avail") | always 5 characters: `1.7TB`, `940GB` | dim `#777777`, state Idle |
| second disk, trouble | DP-0 same place; compact: own group between memory and GPU, with icon | see States | grows; only while in trouble | state Warning or Critical, whole text |
| I/O | DP-0, end of the group, icon md-swap_vertical U+F04E2 | sum of both disks | each number 5 characters, as today | labels R and W dim, numbers white |

Compact icon: `disk_drive` of `material-nf` (md-harddisk), the same as the main disk on DP-0.

Number format, both scripts (matches `.eng(w:3)`: 3 characters plus unit; checked with 0, 36000, 9960, 999600, 5.12e8, 659327983616, 1671679213568):

```awk
# i = smallest unit: 1 = k (I/O), 3 = G (space)
function eng3(v,i,x){while(v/1000^i>=999.5&&i<4)i++;x=v/1000^i;return sprintf(x<9.95?"%.1f":"%3.0f",x) substr("kMGT",i,1) "B"}
```

Thresholds for `/data2`: **yellow at 200 GB or less, red at 50 GB or less** (free, 10^9 bytes, compared unrounded). Reason: Docker data lives there, and image pulls, builds and large copies can take tens of GB in one go, so the main disk's 100/30 warns too late. 200 GB is about 10 % of the disk; today 1670 GB are free, so it stays quiet.

## States of `scripts/disk2.sh` (first match wins)

| # | Condition | `disk2.sh` (DP-0) | `disk2.sh trouble` (compact) | state |
|---|---|---|---|---|
| D0 | `/data2` not in mountinfo, and fstab has no `/data2` line or the line has `noauto` | `""` hidden | `""` hidden | none |
| D1 | `/data2` in fstab without `noauto`, not in mountinfo | `data2 not mounted` | same + icon | Critical |
| D2 | mounted; per-mount options contain `ro`, or super options contain `ro`, `emergency_ro` or `shutdown` (whole words between commas) | `data2 read-only` | same + icon | Critical |
| D3 | `df` fails, takes over 2 s, or prints no number | `data2 ERR` | same + icon | Critical |
| D4 | free ≤ 50e9 | `data2  45GB` | same + icon | Critical |
| D5 | free ≤ 200e9 | `data2 180GB` | same + icon | Warning |
| D6 | else | `<span color='#777777'>1.7TB</span>` | `""` hidden | Idle |

Red for "not mounted": Docker cannot reach its data, and anything that writes to `/data2` may fill the main disk instead.
The name in the text is the basename of the mount path. Output is always one JSON line from `jq -nc`, exit 0. DP-0 output has no `icon` field; compact output has `"icon":"disk_drive"` when the text is not empty.

## Script `scripts/disk2.sh`

- Constants on top: `WARN_GB=200`, `CRIT_GB=50`. Function `normal()` prints the D6 text and nothing else, so an option switch touches one place.
- Overrides for tests: `DISK2_PATH` (default `/data2`), `DISK2_MOUNTINFO` (`/proc/self/mountinfo`), `DISK2_FSTAB` (`/etc/fstab`), `DISK2_DF` (a file used in place of the `df` output line for `/data2`), `DISK2_DF_ROOT` (the same for `/`).
- Mount line: the **last** mountinfo line whose field 5 equals the path. Per-mount options = field 6; super options = last field. fstab: skip comments, field 2 equals the path, options = field 4.
- Space: `LC_ALL=C timeout 2 df -B1 --output=avail,size,pcent PATH | tail -1`. Never run `df` for `/data2` unless mountinfo lists it.
- Mode `list`: tooltip lines (below).

## Script `scripts/disk-io.sh` (replaces the `disk_iostats` block)

- Disks: `/` and `/data2`, each found **by mount point** in mountinfo at every run: field 3 is `major:minor`, counters in `/sys/dev/block/<major:minor>/stat`. This answers "what if dm-0 is no longer root": nothing breaks, dm numbers are never used.
- If major is 0 (btrfs) and the mount source starts with `/dev/`: use `/sys/class/block/<basename of readlink -f source>/stat`.
- `/data2` not mounted or without counters: it counts as 0, silently. Both paths on the same device: count it once. `/` without counters: text `IO ERR`, state Critical.
- Stat fields 3 (sectors read) and 7 (sectors written), times 512.
- State file `${DISKIO_STATE:-${XDG_RUNTIME_DIR:-/tmp}/custom_barista}/disk-io`, directory mode 0700, written as temp file + `mv`: time, then per mount: device id, both counters, last two rates.
- Rate = difference / elapsed seconds (`EPOCHREALTIME`). Rate is 0 when there is no earlier state, the device id changed, a counter went down, or more than 30 s passed. Under 0.5 s since the last run: print the stored rates and keep the state.
- Text: `<span color='#777777'>R</span> 0.0kB <span color='#777777'>W</span>  36kB`, state Idle, icon `disk_drive`.
- Overrides for tests: `DISKIO_SYS` (default `/sys`), `DISKIO_NOW`, `DISKIO_STATE`, plus `DISK2_PATH` and `DISK2_MOUNTINFO`.
- Mode `list`: one line per mounted disk with the stored rates; does not write the state.

## config.toml

Leave the `disk_space` block as it is. Replace the `disk_iostats` block with these two:

```toml
[[block]]
block = "custom"
command = "~/projects/custom_barista/scripts/disk2.sh"
json = true
interval = 20
hide_when_empty = true
merge_with_next = true
format = "{ $icon |}$text.pango-str() "

[[block]]
block = "custom"
command = "~/projects/custom_barista/scripts/disk-io.sh"
json = true
interval = 2
[block.icons_overrides]
disk_drive = "\U000F04E2" # md-swap_vertical
```

## scripts/gen-compact.sh

1. Dropped blocks: `disk_space`, the `disk-io.sh` command and the usage block (`disk_iostats` leaves the pattern).
2. In the kept `disk2.sh` block rewrite `disk2.sh"` to `disk2.sh trouble"`.
3. When the current block is `disk2.sh`, remove `merge_with_next` from the block before it (memory). Without this, memory glues onto the GPU block whenever `/data2` is fine. `disk2.sh` loses its own flag through the existing rule.

`scripts/test.sh`: merge flags become 10 on DP-0 and stay 7 on DP-2; the two `disk_iostats` greps become `disk-io\.sh`. Update the header comment of `scripts/gen-compact.sh` and the DP-2 comment in `i3/bars.conf.tmpl` ("no disk" becomes "second disk only when in trouble").

## Tooltip and click

- `scripts/hover/keys.toml`: `custom` + `disk2.sh` → key `disk`; `custom` + `disk-io.sh` → key `io` (replaces the `disk_iostats` rule). The main number and the second number show the same text.
- `scripts/hover-daemon.py` `text()`: keys `disk` and `io` are read fresh each time, like `ddc-`.
- Key `disk`, at most 6 lines:

```
Free space (GB = 10^9 bytes)
/  659GB free of 2.0TB, 65% used
/data2  1.7TB free of 2.0TB, 16% used
/ yellow at 100 GB, red at 30 GB
/data2 yellow at 200 GB, red at 50 GB
```

- Line 3 by state: D0 leaves out lines 3 and 5; D1 `/data2  not mounted`, with line 6 `Check: systemctl status data2.mount`; D2 the normal line plus `, read-only`, with line 6 `Check: journalctl -k -g ext4`; D3 `/data2  no answer from df`.
- Key `io`, at most 3 lines: `Disk read (R) and write (W) per second, both disks added up`, then `/  R 0.0kB  W  36kB` and `/data2  R 0.0kB  W 0.0kB`. Without `/data2`: first line ends after "per second", no third line.
- Click: none on either block, as on the main disk today. Mounting needs root, so the bar offers no button for it.

## Edge cases

| Case | Result |
|---|---|
| machine without `/data2` (no fstab line) | D0: hidden, no gap, no double separator; I/O shows `/` only |
| user `anatolii`, same machine | same view as `anatoly`; no file of another user is read, state is in his own runtime directory |
| booted without the disk (`nofail`) | D1 on both bars |
| disk mounted or unmounted while the bar runs | follows within 20 s; I/O within 2 s |
| `/data2` directory exists but is not mounted | D1, never the free space of `/` |
| another disk mounted (USB backup, dm-2) | ignored |
| dm-0 and dm-1 swapped after a boot | same output (test t12) |
| read-only and low at once | D2 |
| counters restart or suspend | 0.0kB for one tick, never negative or huge |

## Tests (`scripts/test.sh`, fixtures in `scripts/testdata/disk2/`; no real disk needed)

Fixtures: `mi_ok`, `mi_ro`, `mi_emerg` (super options `rw,emergency_ro`), `mi_none` (only `/`), `mi_swap` (`/` = 253:1, `/data2` = 253:0), `fstab_yes`, `fstab_noauto`, `fstab_none`, `df_ok` (`1671679213568 1967831326720 16%`), `df_180`, `df_45`, `df_200` (exactly 200000000000), `df_bad` (empty), `sys1/dev/block/{253:0,253:1}/stat` and `sys2/...` (same counters plus a known number of sectors), `sys2swap/...` (the two devices exchanged).

| # | Input | Expect: text, state |
|---|---|---|
| t1 | mi_ok, df_ok | `1.7TB`, Idle, dim span, no icon |
| t2 | t1 with `trouble` | empty text |
| t3 | mi_ok, df_180, both modes | `data2 180GB`, Warning; icon only with `trouble` |
| t4 | df_200 | `data2 200GB`, Warning |
| t5 | df_45 | `data2  45GB`, Critical |
| t6 | mi_none, fstab_yes, both modes | `data2 not mounted`, Critical |
| t7 | mi_none with fstab_none, then fstab_noauto | empty text, exit 0, nothing on stderr |
| t8 | mi_ro, then mi_emerg | `data2 read-only`, Critical |
| t9 | df_bad | `data2 ERR`, Critical |
| t10 | I/O first run, no state | `R 0.0kB W 0.0kB`, Idle |
| t11 | I/O: sys1 at time T, sys2 at T+2: `/` read +2000000 sectors, `/data2` written +2000000 sectors | `R 512MB W 512MB` |
| t12 | t11 with mi_swap and swapped counters | same text as t11 |
| t13 | I/O: sys2 then sys1 (counters go down); mi_ok then mi_swap | `R 0.0kB W 0.0kB` |
| t14 | I/O with mi_none | rates of `/` only, nothing on stderr |
| t15 | plain-text length of I/O at 0, 36 kB, 999.6 kB, 512 MB | always 15 |
| t16 | `explain.sh disk` and `io` with t1, t6, t7 inputs | at most 6 lines; `/data2` absent for t7 |
| t17 | `gen-compact.sh -` | has `disk2.sh trouble`, no `disk-io.sh`; memory has no merge flag |

## Acceptance checks

1. `bash scripts/test.sh | tail -5`: 0 failures.
2. After deploy, crop both bars: DP-0 shows `659GB 1.7TB` with a dim second number and one group (no separator inside); compact looks as today, with a separator between memory and GPU.
3. Temporary config copies rendered with `docs/design/DISK2-second-ssd/render/render.sh` and the t3, t6 and t8 inputs match `img/a-low.png`, `img/a-off.png`, `img/a-ro.png`, `img/s-low.png`, `img/s-off.png` in text, colour and grouping. Never unmount the real disk.
4. `dd if=/dev/zero of=<a scratch file on / > bs=1M count=2000 oflag=direct`: W rises, the width does not move.
5. Hover on both disk numbers and on R/W shows the texts above with live values.

## Switching to another option later

| Choice | Change |
|---|---|
| Q1 B | `normal()` prints `<span color='#777777'>` + U+F104B + `</span>`; on DP-0 the D1-D5 texts get U+F104B and a space in front |
| Q1 C | `normal()` prints both fill bars dim, each `▁▂▃▄▅▆▇█` at position ceil(used % / 12.5), at least 1; on DP-0 the D3-D5 texts get the dim main bar, the second bar and a space in front; D1 and D2 have no bars |
| Q2 main disk only | drop `/data2` from the disk list in `disk-io.sh`; tooltip `io` keeps only `/` |

Only t1, t3-t6, t8, t9 (Q1) or t11, t12 (Q2) change; config, compact rules and tooltip wiring stay.
Page images: `python3 docs/design/DISK2-second-ssd/render/gen.py <dir>` writes the config copies; then `render.sh` and `crop.py` from the same directory.
