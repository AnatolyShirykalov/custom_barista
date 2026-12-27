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
