# DISK2 step b2: number plus fill bars (delta on option A, bar-designer, 2026-12-25)

User (2026-12-25): "DISK2 picks: Q1-A (second grey number), Q1-C (two small fill bars), Q2-A (speed of both disks)".
Base: `docs/design/DISK2-second-ssd/spec.md`, option A as built in bdedc7d. Everything not named here stays: thresholds, I/O block, compact bar, click, tooltip wiring.

## Layout

**Each disk's bar is glued to the end of its own number**: `659GB▅ 1.7TB▁` (`docs/design/DISK2-second-ssd/img/ac-normal.png`). A bar is one character: dim fill on a dark track.

| Layout | Characters more than before DISK2 (option A alone: 6) | Verdict |
|---|---|---|
| **bar next to its number** | **8 (96 px)** | chosen: position says which disk it is, nothing to learn |
| both bars after the numbers, `659GB 1.7TB ▅▁` (`docs/design/DISK2-second-ssd/img/ac-pair.png`) | 9 (108 px) | rejected: the two cells still melt into one step shape, you must know the order, and the main bar stands away from the main number |

Why the track: without it `▁` reads as an underscore (`1.7TB_`), and an empty bar would be invisible. It costs no width.
Why dim, not white: a white block was the brightest thing on the bar, every day.

## Elements

| Element | Glyph | Colour |
|---|---|---|
| fill | one of: space U+0020, `▁` U+2581, `▂` U+2582, `▃` U+2583, `▄` U+2584, `▅` U+2585, `▆` U+2586, `▇` U+2587, `█` U+2588 | `#777777` (dim), in every state |
| track (cell background) | none, pango `background` | `#333333`, in every state |

- **Meaning**: the number is free space, the bar is used space. Fuller bar = less room.
- **Rounding**: full eighths of used / (used + available), rounded **down**, on both disks. So `▇` is 87.5 % and up and `█` appears only when the disk is really full. (The mocks of option C rounded up: `▆▂` there is `▅▁` here.) Under one eighth the cell is an empty track.
- **Colour rule**: warning and alert colour the number, never the bar: one accent per state, same on both disks. This differs from `docs/design/DISK2-second-ssd/img/c-low.png`, where the second bar was coloured too.
- **Width**: always 1 character per bar; normal day always 8 characters more than before DISK2.

## Main disk: native block

The native `disk_space` block draws it; the 100/30 GB colours stay native. Checked in the v0.40.1 source and rendered with the real block, with thresholds raised in a copy to force yellow and red.

- `$percentage` cannot be used: with `info_type = "available"` it is the *free* percentage. `info_type = "used"` would turn the 100/30 GB thresholds around.
- `$used.bar(v:true,max_value:N)` works. N is used + available bytes of `/`, today 1867e9 (`df -B1 --output=used,avail /`). It must be written out in digits in the config. It changes only when `/` is resized or moved to another disk; the config comment says so. An error of 5 % moves the bar by at most one step.
- Not drawn by `disk2.sh`: that would copy the main disk's state into a second block with its own refresh.

## States

"Main" is `659GB▅` in every D state: the main disk's bar does not depend on `/data2`.

| # | `/data2` part on DP-0 | Bar | Colour of the text | Compact bar |
|---|---|---|---|---|
| D0 no such disk | hidden; only the main number and its bar are left | none | none | hidden |
| D1 not mounted | `data2 not mounted` (`docs/design/DISK2-second-ssd/img/ac-off.png`) | none | red | as in the base spec |
| D2 read-only | `data2 read-only` | none | red | as in the base spec |
| D3 no answer | `data2 ERR` | none | red | as in the base spec |
| D4 free ≤ 50 GB | `data2  45GB▇` | dim, `▇` (`█` when `df` says 100 %) | red | `data2  45GB`, no bar |
| D5 free ≤ 200 GB | `data2 180GB▇` (`docs/design/DISK2-second-ssd/img/ac-low.png`) | dim, `▇` | yellow | `data2 180GB`, no bar |
| D6 normal | `1.7TB▁` (`docs/design/DISK2-second-ssd/img/ac-normal.png`) | dim | dim | hidden |

| Main disk | Shows | Colour |
|---|---|---|
| normal | `659GB▅` | number white, bar dim |
| free ≤ 100 GB | ` 95GB▇` (`docs/design/DISK2-second-ssd/img/ac-main-low.png`) | number yellow, bar dim |
| free ≤ 30 GB | ` 28GB▇` | number red, bar dim |

D1-D3 have no bar because there is no trustworthy number to draw. The compact bar gets no fill bars: it shows `/data2` only in trouble, and then the number and colour say everything.

## Tooltip

Only line 1 of key `disk` changes, so it stays at 6 lines or fewer in every state:

```
Number: free GB (10^9 bytes); small bar: used space
/  659GB free of 2.0TB, 65% used
/data2  1.7TB free of 2.0TB, 16% used
/ yellow at 100 GB, red at 30 GB
/data2 yellow at 200 GB, red at 50 GB
```

## Changes

Apply `docs/design/DISK2-second-ssd/ac.patch` from the project root: `git apply docs/design/DISK2-second-ssd/ac.patch`. It was made against bdedc7d and run in a copy of the repo: `scripts/test.sh` pass=334 fail=0 (324 before). It contains all of the following; nothing else changes.

`config.toml`, `disk_space` block, the `format` line becomes:

```toml
# small bar = used space; max_value = used + avail bytes of / (df -B1): update it when / gets another size
format = " $icon $available.eng(prefix:G,w:3)<span color='#777777' background='#333333'>$used.bar(v:true,max_value:1867000000000)</span> "
```

`scripts/disk2.sh`: new function `bar()`; `normal()` prints the dim number and then `$(bar)`; D4 and D5 append `$(bar)` unless the mode is `trouble`; tooltip line 1.

```bash
bar() {
  local g=(' ' ▁ ▂ ▃ ▄ ▅ ▆ ▇ █) u=${pct%\%}; [[ $u =~ ^[0-9]+$ ]] || u=0
  printf "<span color='#777777' background='#333333'>%s</span>" "${g[u*8/100]}"
}
```

It must stay an array: the script runs with `LC_ALL=C`, where `${string:n:1}` cuts bytes. `df` rounds its percentage up, so this bar can step up to one percentage point early.

`compact.toml`: regenerate with `scripts/gen-compact.sh`; the result must be unchanged.

## Tests (`scripts/test.sh`)

| # | Input | Expect |
|---|---|---|
| t1 changed | mi_ok, df_ok | `1.7TB▁`, Idle, no icon |
| t2, t3b unchanged | `trouble` mode | empty; `data2 180GB` without a bar |
| t3 changed | df_180 | `data2 180GB▇`, Warning |
| t4 changed | df_200 | `data2 200GB▇`, Warning |
| t5 changed | df_45 | `data2  45GB▇`, Critical |
| t6-t9 unchanged | D0-D3 | no bar |
| t16-disk changed | tooltip | new line 1 |
| t18 new | `df` percentage 12, 13, 50, 87, 88, 99, 100, `-` | empty, `▁`, `▄`, `▆`, `▇`, `▇`, `█`, empty; cell colours `#777777` on `#333333` |
| t19 new | `config.toml`, `compact.toml` | the native bar with its colours is on DP-0 only |

## Acceptance checks

1. `bash scripts/test.sh | tail -5`: 0 failures. `git diff --stat -- compact.toml` prints nothing.
2. `df -B1 --output=used,avail / | awk 'NR==2{s=$1+$2; exit !(s>1.85e12 && s<1.89e12)}' && echo ok` prints `ok` (max_value fits this disk).
3. After deploy, the DP-0 crop matches `docs/design/DISK2-second-ssd/img/ac-normal.png`: both bars dim on a dark track, no gap between a number and its bar, one group. DP-2 looks as before.
4. A temporary config copy with the t3 and t6 inputs, rendered with `docs/design/DISK2-second-ssd/render/render.sh`, matches `docs/design/DISK2-second-ssd/img/ac-low.png` and `docs/design/DISK2-second-ssd/img/ac-off.png`.
5. In a temporary copy, `warning = 700.0` turns the main number yellow and `alert = 700.0` with `warning = 800.0` turns it red, while its bar stays dim.
6. Hovering either disk number shows the tooltip above.

Images: `python3 docs/design/DISK2-second-ssd/render/gen-ac.py <dir>`, then `render.sh` (width 3840) and `crop.py ... 1 1 --zoom 2`. The `/` number and bar are the real native block, except in `ac-main-low.png`; the `/data2` and I/O values are frozen.
