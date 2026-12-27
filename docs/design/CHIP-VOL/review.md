# CHIP-VOL: look and usability review of 2a9d7d0 (and of the spec, 2ce2713)

**Verdict: accept.** Nothing holds back the push. Finding 1 is worth a small follow-up soon.

used (2026-12-27): fresh crops of both live bars with the real level (` -9`, grey; `amixer` reads 75). Wheel and buttons: real i3bar + i3status-rs in a private Xvfb with the fake amixer, not the user's bar.

## What was checked

| Point | Result |
|---|---|
| Icon | U+F0030 renders on both bars; the amplifier box is easy to tell from the speaker cone, and from the chip icon of the memory block |
| Colour | icon and number dim at 75; yellow for another level and `MUT`, red for `ERR` (spec pictures, script output) |
| Spacing | no line between volume and chip level, line before the date kept, both bars |
| Width | field is 3 cells in all states tried (75, 74, 71, 0, 87, muted, error); no jump while scrolling |
| User's look rules | second number of one kind: few characters, dim on a normal day, colour and words only in trouble: met; fixed width: met |
| `-9` beside `100%` | good enough: the minus sign keeps it from reading as a second volume; the unit is in the hover text; ` dB` in the bar would cost 3 cells every day |
| Wheel | one notch 75 -> 71 -> 67, up 67 -> 71, about 0.1 s each; 5 fast down notches all count; 8 fast up from 75 end at 79 |
| Buttons | left 71 -> 75; right and middle change nothing |
| Popup | the daemon's own popup window with this text: 933 x 140 px, no wrap, fits both monitors |
| Claims | says nothing about line out or headphones, which are untested; the USB/HDMI line follows from the control being on the onboard card |

## Findings, by value

1. **Left click can get very loud (spec 12, not a builder error).** From 7 (-60 dB) one click goes straight to 75: +51 dB (fake amixer: 7 -> 75). That is the November case, where the normal volume had been pushed to 212 %. The same button on the volume beside it opens pavucontrol, so a slip of one block is likely just when the sound is odd. A fast scroll from 7 also reaches 75. The only protection is the last sentence of the hover text.
   Proposal: one left click raises by at most 16 raw steps (12 dB) and stops at 75; from above 75 it still goes to 75 at once. From -60 dB that is 5 clicks. The same cap for scrolling is not needed: the wheel is a deliberate move and the number is seen climbing.
2. **Hover text does not say why the number matters.** Someone who forgot reads "dB below full", but not "if this is low, everything is quiet, whatever the volume says". "Quiet before?" is hard to understand. Proposed lines 1 and 5 (at most 85 characters; the longest line today has 83):
   - `Sound chip's own level (ALC1220 Master), after the normal volume. 0 dB = full.`
   - `Left click: back to -9 dB, unmuted. If it was low: turn the normal volume down first.`
3. **Error popup still offers scroll and click**, which do nothing in that state (spec 14). Drop the last two lines there. Rare, low.

Left click differs from brightness and contrast (there: read again, harmless; here: a write). That is acceptable for a number with one normal value, once finding 1 is done.

## Not checked

Wheel, click and hover popup on the user's own bars (user at the machine); how the levels sound; whether Master changes line out or headphones.

## Review of CHIP-VOL2 (61bc361)

2026-12-27, look, wording and fit with the spec (the code has its own review). **Verdict: accept.**

used: two screenshots of both live bars, 19 s apart, real level 75: grey amplifier icon and grey ` 86` on DP-0 and DP-2. States other than normal: script output with the fake amixer.

1. **Earlier findings: all three closed.**

| Finding | Now |
|---|---|
| 1 left click too loud | from raw 7, clicks 1 s apart give 23, 39, 55, 71, 75; a faster click writes nothing (stricter than proposed) |
| 2 hover text | line 1 says "after the normal volume", the last line says what to do if the level was low; "Quiet before?" is gone |
| 3 error popup | three lines, no scroll or click offer |

2. **0-100 as the user decided: met on both monitors.** Plain number without `%`, dim at 86, no dB in the bar. The icon renders, the number is readable, no error block, and the line before the date is there. No block from the keyboard layout to the date moved between the two screenshots. The field is 3 cells for `  0`, `  8`, ` 82`, `100`, `MUT` and `ERR`, so neighbours stay put.
3. **Hover text: clear enough.** It says what the level is, its scale, the normal value, what the colours mean and what each action does; dB appears only in line 2. The numbers are right: a notch moves 4 or 5, a click raises 19 at most. The longest line is 77 characters (83 before).

Optional, not a fix: the hover text does not say that a raising click counts only once a second, so a quick second click seems dead. If the line is touched again: `Left click: to 86 (19 up at most, once a second), unmute.`, with the "If low" advice on its own line.

Not checked: wheel, click and the hover popup window on the real bars (user may be at the machine); yellow and red on the real bars.

**Hover text of cafeccf (2026-12-27): accept.** The "Optional" point above is done.
- Clear and short: one idea per line, and "once a second" explains a click that seems dead. It matches spec 9, 12 and 16; in the fake, clicks from raw 7 at 0, 0.2 and 1.3 s give 23, 23, 39.
- Fit: 6 lines, the limit `scripts/test.sh` sets for a hover text (3 on error). The daemon's popup style in a private Xvfb gives 867 x 164 px for normal and low, 889 x 164 muted, 867 x 92 error; nothing wraps, and it fits both monitors. A further line would break the limit.
- Optional, same line count: `If low: lower normal volume first.` now stands alone and is terse. `If the level is low, turn the normal volume down before raising it.` is easier for a newcomer.
