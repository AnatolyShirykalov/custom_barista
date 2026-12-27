#!/usr/bin/env bash
# Runs the spec test table against testdata/. Prints failures and a summary line.
d=$(cd "$(dirname "$0")" && pwd); t=$d/testdata; pass=0; fail=0
gd=$(mktemp -d); cj=$(mktemp); trap 'rm -f "$cj"; rm -rf "$gd"' EXIT
strip() { sed 's/<[^>]*>//g'; }
check() { # name json expected_text expected_state
  jq -e . >/dev/null 2>&1 <<<"$2" || { echo "FAIL $1: invalid JSON: $2"; fail=$((fail+1)); return; }
  local txt st; txt=$(jq -r .text <<<"$2" | strip); st=$(jq -r '.state // ""' <<<"$2")
  if [ "$txt" == "$3" ] && { [ -z "$4" ] || [ "$st" == "$4" ]; }; then pass=$((pass+1))
  else echo "FAIL $1: got '$txt' [$st], want '$3' [$4]"; fail=$((fail+1)); fi; }
check freq1 "$("$d/freq.sh" "$t/freq1")" "1 0 0 2 1 0" Idle
check freq2 "$("$d/freq.sh" "$t/freq2")" "0 12 0 0 0 0" Idle
o=$("$d/freq.sh" "$t/freq3"); check freq3 "$o" "0 0 0 0 0 0 1" Idle
grep -q "#ff0000'>1</span> *\"" <<<"$o" && pass=$((pass+1)) || { echo "FAIL freq3: last color"; fail=$((fail+1)); }
check freq4 "$("$d/freq.sh" "$t/freq4")" "FREQ ERR" Critical
# claude-usage.sh (u1-u17): fixtures in testdata/u1, fixed NOW, CU_API_FIXTURE always set (no network)
U=$t/u1; NOW=1795003200; RES=1795009560; ucache=$gd/rl.json; find "$U/proj" -name '*.jsonl' -exec touch -d "@$NOW" {} +
fresh() { usd=$(mktemp -d -p "$gd"); }
wc_() { printf '{"ts":%s,"five_hour":{"pct":%s,"resets_at":%s},"seven_day":%s}\n' "$1" "$2" "$3" "${4:-null}" >"$ucache"; }
un() { CU_NOW=$NOW CU_PROJECTS=$U/proj CU_CREDS=${CRED:-$U/creds.json} CU_CACHE=$ucache CU_STATE_DIR=$usd CU_API_FIXTURE=${FX:-$U/api_000} "$d/claude-usage.sh"; }
body=" 3.4M \$1.85 cache 90% 1h46m"
sp7=" 7d  ?% "
fresh; wc_ $((NOW-60)) 53 $RES; o=$(un); check u1 "$o" "53%  $body$sp7" Idle
jq -r .text <<<"$o" | grep -q '#777777">7d  ?%' && pass=$((pass+1)) || { echo "FAIL u1: 7d unknown dim"; fail=$((fail+1)); }
jq -r .text <<<"$o" | grep -q '#777777">cache</span>' && pass=$((pass+1)) || { echo "FAIL u1: cache label not dim"; fail=$((fail+1)); }
wc_ $((NOW-60)) 70 $RES; check u2 "$(un)" "70%  $body$sp7" Idle
wc_ $((NOW-60)) 70.4 $RES; check u3 "$(un)" "70%  $body$sp7" Idle
w7() { wc_ $((NOW-60)) 53 $RES "{\"pct\":$1,\"resets_at\":$((NOW+86400))}"; }
w7 70; o=$(un); check u18 "$o" "53%  $body 7d 70% " Idle
jq -r .text <<<"$o" | grep -q '#777777">7d 70%' && pass=$((pass+1)) || { echo "FAIL u18: 7d dim"; fail=$((fail+1)); }
w7 71; o=$(un); check u19 "$o" "53%  $body 7d 71% " Idle
jq -r .text <<<"$o" | grep -q '#dddd66">7d 71%' && pass=$((pass+1)) || { echo "FAIL u19: 7d colour"; fail=$((fail+1)); }
w7 91; o=$(un); check u20 "$o" "53%  $body 7d 91% " Idle
jq -r .text <<<"$o" | grep -q '#dd6666">7d 91%' && pass=$((pass+1)) || { echo "FAIL u20: 7d colour"; fail=$((fail+1)); }
wc_ $((NOW-60)) 53 $RES '{"pct":91,"resets_at":1}'; check u21 "$(un)" "53%  $body$sp7" Idle
w7 0.3; check u22 "$(un)" "53%  $body 7d  0% " Idle
w7 100; check u23 "$(un)" "53%  $body 7d 99% " Idle
wc_ $((NOW-60)) 90 $RES; check u4a "$(un)" "90%  $body$sp7" Idle
wc_ $((NOW-60)) 95 $RES; check u4b "$(un)" "95%  $body$sp7" Idle
fresh; wc_ $((NOW-600)) 53 $RES; check u5 "$(FX=$U/api_200 un)" "37%  $body$sp7" Idle
[ "$(jq .next_at "$usd/api.json")" == $((NOW+180)) ] && pass=$((pass+1)) || { echo "FAIL u5: next_at"; fail=$((fail+1)); }
fresh; printf '{"ts_ok":%s,"next_at":%s,"status":"ok","five_hour":null}\n' $((NOW-900)) $((NOW+100)) >"$usd/api.json"
check u6 "$(FX=$U/api_200 un)" "53%  $body$sp7" Idle
fresh; check u7 "$(FX=$U/api_429 un)" "53%  $body$sp7" Idle
[ "$(jq .next_at "$usd/api.json")" == $((NOW+600)) ] && pass=$((pass+1)) || { echo "FAIL u7: next_at"; fail=$((fail+1)); }
fresh; cp "$U/creds.json" "$gd/creds"; touch -d @1000000000 "$gd/creds"; wc_ $((NOW-1200)) 53 $RES
o=$(FX=$U/api_401 CRED=$gd/creds un); check u8 "$o" "53%  $body$sp7" Idle
jq -r .text <<<"$o" | grep -q '#777777">53%</span>' && [ "$(jq -r .status "$usd/api.json")" == stale ] && pass=$((pass+1)) || { echo "FAIL u8: dim pct / stale status"; fail=$((fail+1)); }
check u9 "$(FX=$U/api_200 CRED=$gd/creds un)" "53%  $body$sp7" Idle
touch -d "@$NOW" "$gd/creds"; check u10 "$(FX=$U/api_200 CRED=$gd/creds un)" "37%  $body$sp7" Idle
fresh; wc_ $((NOW-60)) 53 $((NOW-60)); check u11 "$(un)" "" ""
fresh; rm -f "$ucache"; check u12 "$(un)" "?%   4.4M \$5.85 cache 69% -h--m 7d  ?%  " Idle
fresh; wc_ $((NOW-1200)) 53 $RES; check u13 "$(FX=$gd/nonexistent CRED=$U/creds_expired.json un)" "53%  $body$sp7" Idle
! grep -rq TESTTOKEN-u1 "$gd"/tmp.* && pass=$((pass+1)) || { echo "FAIL u14: token leaked into state"; fail=$((fail+1)); }
rm -f "$ucache"; o=$(CU_CACHE=$ucache "$d/claude-rl-tap.sh" <"$U/sl_rl.json")
[ -z "$o" ] && [ "$(jq -c '[.five_hour.pct,.five_hour.resets_at,(.ts|type)]' "$ucache")" == '[53,1795009560,"number"]' ] && pass=$((pass+1)) || { echo "FAIL u15: tap"; fail=$((fail+1)); }
sum=$(cksum <"$ucache"); o=$(CU_CACHE=$ucache "$d/claude-rl-tap.sh" <"$U/sl_norl.json")
[ -z "$o" ] && [ "$(cksum <"$ucache")" == "$sum" ] && pass=$((pass+1)) || { echo "FAIL u15: tap without rate_limits"; fail=$((fail+1)); }
check gpu1 "$("$d/gpu.sh" "$t/gpu_ok")" "34° 5.0GB" Idle
check gpu2 "$("$d/gpu.sh" "$t/gpu_bad")" "GPU ERR" Critical
check gpu3 "$("$d/gpu.sh" "$t/gpu_multi")" "34° 5.0GB" Idle
printf '99, 16303\n' > "$cj"; check gpu4 "$("$d/gpu.sh" "$cj")" "99°  17GB" Critical
# constant text length across small/large values
len() { jq -r .text <<<"$1" | strip | awk '{print length($0)}'; }
ub='{"pct":53,"tok":3400000,"cost":1.85,"ch":90,"left":6360,"stale":false,"w":null}'; base=$(len "$("$d/claude-usage.sh" --render "$ub")")
for kv in pct:0 pct:5 pct:100 pct:null tok:0 tok:5 tok:999 tok:999950 tok:200000 tok:53300000 cost:0 cost:9.994 cost:9.995 cost:99.96 cost:999.6 cost:1234 cost:12345 ch:0 ch:100 left:0 left:59 left:299 left:300 w:null w:70 w:71 w:99 w:150; do
  o=$("$d/claude-usage.sh" --render "$(jq -c --arg k "${kv%%:*}" --argjson v "${kv#*:}" '.[$k]=$v' <<<"$ub")")
  [ "$(len "$o")" == "$base" ] && [ "$base" == 40 ] && pass=$((pass+1)) || { echo "FAIL u16 $kv: '$(jq -r .text <<<"$o" | strip)' len $(len "$o")"; fail=$((fail+1)); }
done
# per-part colours (u24-u27): 5h 70/71/90/91, cache 69/70/89/90, 7d 92 -> state stays Idle; hex match config.toml
pc() { jq -r .text <<<"$1" | grep -q "foreground=\"$2\">$3<" && pass=$((pass+1)) || { echo "FAIL $4: '$3' not $2"; fail=$((fail+1)); }; }
for kv in 70:#66dd66 71:#dddd66 90:#dddd66 91:#dd6666; do
  o=$("$d/claude-usage.sh" --render "$(jq -c --argjson v "${kv%%:*}" '.pct=$v' <<<"$ub")"); pc "$o" "${kv#*:}" "${kv%%:*}%" u24
done
for kv in 69:#dd6666 70:#dddd66 89:#dddd66 90:#66dd66; do
  o=$("$d/claude-usage.sh" --render "$(jq -c --argjson v "${kv%%:*}" '.ch=$v' <<<"$ub")"); pc "$o" "${kv#*:}" "${kv%%:*}%" u25
done
o=$("$d/claude-usage.sh" --render "$(jq -c '.w=92' <<<"$ub")"); check u26 "$o" "53%   3.4M \$1.85 cache 90% 1h46m 7d 92% " Idle
for c in good_fg:66dd66 warning_fg:dddd66 critical_fg:dd6666 info_fg:777777; do grep -q "^${c%%:*} = \"#${c#*:}\"" "$d/../config.toml" && pass=$((pass+1)) || { echo "FAIL u27: ${c%%:*} differs from claude-usage fallback"; fail=$((fail+1)); }; done
e=$(mktemp -d -p "$gd"); o=$(CU_NOW=$NOW CU_PROJECTS=$e CU_CREDS=$e/none CU_CACHE=$e/rl.json CU_STATE_DIR=$e "$d/claude-usage.sh")
check u28 "$o" "cc …                                    " Idle
jq -r .text <<<"$o" | grep -q '^<span foreground="#777777">cc …' && [ "$(len "$o")" = "$base" ] && pass=$((pass+1)) || { echo "FAIL u28: placeholder dim/width"; fail=$((fail+1)); }
o=$(EXPLAIN_DRY=1 "$d/explain.sh" ccusage); grep -q cache <<<"$o" && ! grep -q 'CH' <<<"$o" && pass=$((pass+1)) || { echo "FAIL u17: explain text"; fail=$((fail+1)); }
printf '99, 16303\n' > "$cj"; o=$("$d/gpu.sh" "$cj"); printf '9, 5\n' > "$cj"; o2=$("$d/gpu.sh" "$cj")
[ "$(len "$o")" == "$(len "$o2")" ] && pass=$((pass+1)) || { echo "FAIL gpuwidth"; fail=$((fail+1)); }
# compact.toml (DP-2 bar) is generated from config.toml and must be in sync and without the dropped parts
"$d/gen-compact.sh" - | cmp -s - "$d/../compact.toml" && pass=$((pass+1)) || { echo "FAIL compact: out of sync, run scripts/gen-compact.sh"; fail=$((fail+1)); }
mkdir "$gd/gcargs"; ! (cd "$gd/gcargs" && "$d/gen-compact.sh" --help 2>/dev/null) && [ -z "$(ls -A "$gd/gcargs")" ] && pass=$((pass+1)) || { echo "FAIL compact: --help must exit non-zero and write nothing"; fail=$((fail+1)); }
grep -qE 'disk_space|disk-io\.sh|claude-usage\.sh|\$ip' "$d/../compact.toml" && { echo "FAIL compact: dropped block left"; fail=$((fail+1)); } || pass=$((pass+1))
[ "$(grep -cE 'disk_space|disk-io\.sh|claude-usage\.sh"|\$ip ' "$d/../config.toml")" == 4 ] && pass=$((pass+1)) || { echo "FAIL compact: config.toml patterns changed, update gen-compact.sh"; fail=$((fail+1)); }
# D5-R groups: 11 merge flags on DP-0 (6 separators + 2 ddc blocks + disk2 + sound + 1), 8 on DP-2; memory must not glue onto gpu on DP-2
[ "$(grep -c '^merge_with_next = true$' "$d/../config.toml")" == 11 ] && [ "$(grep -c '^merge_with_next = true$' "$d/../compact.toml")" == 8 ] && pass=$((pass+1)) || { echo "FAIL groups: merge_with_next count"; fail=$((fail+1)); }
awk '/^\[\[block\]\]$/ { b = "" } /^block = / { b = $0 } /^merge_with_next/ && b ~ /memory/ { f = 1 } END { exit f }' "$d/../compact.toml" && pass=$((pass+1)) || { echo "FAIL compact: memory still merged"; fail=$((fail+1)); }
# bars.conf generator: per state valid blocks (i3 -C when available); the tray never moves (bar-main, DP-0)
printf 'CONFDIR=/x/conf\n' >"$gd/bars.env"
for st in barista rs off; do  # barista = migrated to rs
  BARS_ENV=$gd/bars.env "$d/barsconf.sh" $st >"$gd/bars.conf" || { echo "FAIL bars $st: generator"; fail=$((fail+1)); continue; }
  n=$(grep -c 'tray_output DP-0' "$gd/bars.conf"); tb=$(grep -B8 'tray_output DP-0' "$gd/bars.conf" | grep -c 'id bar-main')
  docks=$(grep -c 'mode dock' "$gd/bars.conf"); wd=2; [ $st = off ] && wd=0
  rs=$(grep -cE 'status_command (.*hover-tee.py --output DP-[02] -- )?i3status-rs /x/conf/' "$gd/bars.conf"); wr=2
  if [ "$(grep -c '^bar {' "$gd/bars.conf")" = 2 ] && [ "$n$tb" = 11 ] && [ "$docks" = $wd ] && [ "$rs" = $wr ] && ! grep -q @ "$gd/bars.conf" \
     && { ! command -v i3 >/dev/null || { echo "include $gd/bars.conf" >"$gd/i3cfg"; i3 -C -c "$gd/i3cfg" >/dev/null 2>&1; }; }
  then pass=$((pass+1)); else echo "FAIL bars $st: tray on bar-main $n/$tb, dock $docks/$wd, rs commands $rs/$wr or i3 -C"; fail=$((fail+1)); fi
done
# barcycle: concurrent presses are serialized, each one counts (3 presses = off -> rs -> off -> rs), one reload per press
mkdir "$gd/bin"; printf '#!/bin/sh\necho "$@" >>"%s/i3msg.log"\n' "$gd" >"$gd/bin/i3-msg"; chmod +x "$gd/bin/i3-msg"
printf 'BARSCONF=%s/cyc.conf\nI3CFG=%s/cyccfg\n' "$gd" "$gd" >>"$gd/bars.env"; echo "include $gd/cyc.conf" >"$gd/cyccfg"
BARS_ENV=$gd/bars.env "$d/barsconf.sh" off >"$gd/cyc.conf"
for _ in 1 2 3; do PATH=$gd/bin:$PATH BARS_ENV=$gd/bars.env BARCYCLE_SETTLE=0 "$d/barcycle.sh" 2>>"$gd/cyc.err" & done; wait
if [ "$(head -1 "$gd/cyc.conf" | cut -d" " -f3)" = rs ] && [ "$(grep -c reload "$gd/i3msg.log")" = 3 ] && [ ! -s "$gd/cyc.err" ]
then pass=$((pass+1)); else echo "FAIL barcycle: 3 concurrent presses -> $(head -1 "$gd/cyc.conf" | cut -c1-20), reloads $(grep -c reload "$gd/i3msg.log"), stderr: $(head -2 "$gd/cyc.err")"; fail=$((fail+1)); fi
# hover-tee.py (T1a): h1 stdout byte-identical, h2 stdin forwarded + last click tapped, h3 unwritable tap dir, h4 child dies with the wrapper
fk=$t/hover/fake-status.sh; hd=$gd/hover; hin=$gd/fake.in
bash "$fk" </dev/null >"$gd/h.direct"
printf '[\n{"button":1}\n,{"button":9,"x":5}\n' | HOVER_DIR=$hd FAKE_IN=$hin "$d/hover-tee.py" --output DP-0 -- bash "$fk" >"$gd/h.out"; hrc=$?
cmp -s "$gd/h.direct" "$gd/h.out" && [ $hrc = 3 ] && pass=$((pass+1)) || { echo "FAIL h1: wrapper stdout differs or exit $hrc"; fail=$((fail+1)); }
printf '[\n{"button":1}\n,{"button":9,"x":5}\n' | cmp -s - "$hin" && [ "$(jq -c .click "$hd/DP-0.click.json")" = '{"button":9,"x":5}' ] && jq -e '.status[0].full_text == "c" and .output == "DP-0"' "$hd/DP-0.status.json" >/dev/null \
  && pass=$((pass+1)) || { echo "FAIL h2: stdin forwarding or tap files"; fail=$((fail+1)); }
# h2b: an earlier session's tap files are removed at start, the opening "[" is not tapped as a status
echo '{"v":1,"status":[]}' >"$hd/DP-2.status.json"; echo '{}' >"$hd/DP-2.click.json"
HOVER_DIR=$hd FAKE_STOP=1 "$d/hover-tee.py" --output DP-2 -- bash "$fk" </dev/null >/dev/null
[ ! -e "$hd/DP-2.status.json" ] && [ ! -e "$hd/DP-2.click.json" ] && pass=$((pass+1)) || { echo "FAIL h2b: stale or bare-[ tap file: $(head -c 80 "$hd/DP-2.status.json" 2>/dev/null)"; fail=$((fail+1)); }
HOVER_DIR=/proc/nope "$d/hover-tee.py" --output DP-0 -- bash "$fk" </dev/null >"$gd/h3.out" 2>/dev/null; hrc=$?
cmp -s "$gd/h.direct" "$gd/h3.out" && [ $hrc = 3 ] && pass=$((pass+1)) || { echo "FAIL h3: unwritable tap dir, exit $hrc"; fail=$((fail+1)); }
printf '#!/bin/sh\nsleep 4\n' >"$gd/hsleep"; chmod +x "$gd/hsleep"
{ (sleep 4 | HOVER_DIR=$hd "$d/hover-tee.py" --output DP-0 -- "$gd/hsleep" >/dev/null 2>&1) & } 2>/dev/null; sleep 0.5
hw=$(pgrep -f "[h]over-tee.py --output DP-0 -- $gd/hsleep"); kill -9 $hw; sleep 1
pgrep -f "[ ]$gd/hsleep" >/dev/null && { echo "FAIL h4: child survived wrapper kill"; fail=$((fail+1)); pkill -f "[ ]$gd/hsleep"; } || pass=$((pass+1))
# h4b (HOVER-EXIT): the status command ends while the bar still holds stdin open: its exit code, no abort at shutdown
mkfifo "$gd/h.fifo"; exec 9<>"$gd/h.fifo"
HOVER_DIR=$hd timeout 5 "$d/hover-tee.py" --output DP-0 -- sh -c 'exit 7' <"$gd/h.fifo" 9>&- >/dev/null 2>"$gd/h4b.err"; hrc=$?; exec 9>&-
[ $hrc = 7 ] && ! grep -q 'Fatal Python error' "$gd/h4b.err" && pass=$((pass+1)) || { echo "FAIL h4b: stdin held open, exit $hrc (want 7) $(head -1 "$gd/h4b.err" | cut -c1-60)"; fail=$((fail+1)); }
# h4c (HOVER-EXIT2): stdout breaks while stdin is held open and the child keeps running (ignores TERM): no abort, no hang, child gone
printf '#!/bin/sh\ntrap "" TERM PIPE\nwhile :; do echo x; sleep 0.1; done\n' >"$gd/hloop"; chmod +x "$gd/hloop"; exec 9<>"$gd/h.fifo"
HOVER_DIR=$hd timeout -k 1 5 "$d/hover-tee.py" --output DP-0 -- "$gd/hloop" <"$gd/h.fifo" 9>&- 2>"$gd/h4c.err" | head -n 1 >/dev/null; hrc=${PIPESTATUS[0]}; exec 9>&-
[ $hrc = 1 ] && grep -q BrokenPipeError "$gd/h4c.err" && ! grep -q 'Fatal Python error' "$gd/h4c.err" && ! pgrep -f "[ ]$gd/hloop" >/dev/null \
  && pass=$((pass+1)) || { echo "FAIL h4c: stdout broken, exit $hrc (want 1) $(head -1 "$gd/h4c.err" | cut -c1-60)"; fail=$((fail+1)); pkill -9 -f "[ ]$gd/hloop"; }
# h4d: stderr closed, stdin held open: the child's exit code, and the tap error does not land in the bar's stdout
exec 9<>"$gd/h.fifo"
HOVER_DIR=/proc/nope timeout -k 1 5 "$d/hover-tee.py" --output DP-0 -- sh -c 'echo "[{}]"; exit 7' <"$gd/h.fifo" 9>&- >"$gd/h4d.out" 2>&-; hrc=$?; exec 9>&-
[ $hrc = 7 ] && [ "$(cat "$gd/h4d.out")" = '[{}]' ] && pass=$((pass+1)) || { echo "FAIL h4d: stderr closed, exit $hrc (want 7), stdout $(head -c 80 "$gd/h4d.out")"; fail=$((fail+1)); }
# h15: both states wrap both commands with the outputs of the template; HOVER=0 gives plain commands
for st in rs off; do BARS_ENV=$gd/bars.env "$d/barsconf.sh" $st | grep status_command >"$gd/h15.$st"; done
printf 'CONFDIR=/x/conf\nHOVER=0\n' >"$gd/bars0.env"; BARS_ENV=$gd/bars0.env "$d/barsconf.sh" rs | grep status_command >"$gd/h15.0"
grep -q "hover-tee.py --output DP-0 -- i3status-rs /x/conf/config.toml" "$gd/h15.rs" && grep -q "hover-tee.py --output DP-2 -- i3status-rs /x/conf/compact.toml" "$gd/h15.rs" \
  && cmp -s "$gd/h15.rs" "$gd/h15.off" && ! grep -q hover-tee "$gd/h15.0" && grep -q 'status_command i3status-rs /x/conf/config.toml' "$gd/h15.0" \
  && pass=$((pass+1)) || { echo "FAIL h15: barsconf wrapping"; fail=$((fail+1)); }
# explain.sh: every key in hover/keys.toml has a text of at most 6 lines (reboot, runner 11: legend + list); every config block has a key
for n in $(grep '^key = ' "$d/hover/keys.toml" | cut -d'"' -f2); do
  o=$(CHIP_CARD_DIR=$gd/nocard EXPLAIN_DRY=1 "$d/explain.sh" $n 2>&1); [ -n "$o" ] && [ "$(wc -l <<<"$o")" -le $([ $n = reboot ] || [ $n = runner ] && echo 11 || echo 6) ] && pass=$((pass+1)) || { echo "FAIL explain $n"; fail=$((fail+1)); }
done
! grep -q 'explain\.sh' "$d/../config.toml" && pass=$((pass+1)) || { echo "FAIL explain: middle-click popup back in config.toml"; fail=$((fail+1)); }
# hover core (T1b): rows h5-h14 in test_hover.py add their counts to ours
ho=$(CHIP_CARD_DIR=$gd/nocard python3 "$d/hover/test_hover.py" 2>&1); grep '^FAIL' <<<"$ho"
hp=$(grep -o '^pass=[0-9]*' <<<"$ho" | cut -d= -f2); hf=$(grep -o 'fail=[0-9]*$' <<<"$ho" | cut -d= -f2)
[ -n "$hp" ] && { pass=$((pass+hp)); fail=$((fail+hf)); } || { echo "FAIL h5-h14: test_hover.py did not run"; fail=$((fail+1)); }
# h16: hover daemon selftest (imports, key maps of both configs) without a display
hs=$(DISPLAY="" python3 "$d/hover-daemon.py" --selftest 2>&1); hrc=$?
[ $hrc = 0 ] && grep -q '^config.toml .*[0-9]:time' <<<"$hs" && grep -q '^compact.toml .*[0-9]:time' <<<"$hs" \
  && pass=$((pass+1)) || { echo "FAIL h16: hover-daemon.py --selftest rc=$hrc: $(head -c 200 <<<"$hs")"; fail=$((fail+1)); }
# hover-run.sh (T1e) with a fake daemon: r1 backoff 1..16 s then give-up after 6 crashes, r2 exit 0 stops,
# r3 second instance exits, --replace stops the first, r4 --replace leaves a non-hover-run pid alone, r5 HOVER=0
rd=$gd/run; fd="bash $t/hover/fake-daemon.sh"; printf 'HOVER=1\n' >"$gd/run1.env"; printf 'HOVER=0\n' >"$gd/run0.env"
hr() { HOVER_DIR=$rd BARS_ENV=$gd/run${2:-1}.env HOVER_DAEMON="$fd" HOVER_RUN_SLEEP=0.01 FAKE_RC=$1 FAKE_LOG=$gd/starts timeout 20 "$d/hover-run.sh" "${@:3}"; }
hr 1; hrc=$?; dl=$(grep -o 'restart in [0-9]*s' "$rd/hover.log" | grep -o '[0-9]*' | tr '\n' ' ')
[ $hrc = 1 ] && [ "$dl" = "1 2 4 8 16 " ] && [ "$(wc -l <"$gd/starts")" = 6 ] && grep -q '6 crashes in 10 min, giving up' "$rd/hover.log" \
  && pass=$((pass+1)) || { echo "FAIL r1: hover-run rc=$hrc delays '$dl' starts $(wc -l <"$gd/starts")"; fail=$((fail+1)); }
: >"$gd/starts"; hr 0; hrc=$?
[ $hrc = 0 ] && [ "$(wc -l <"$gd/starts")" = 1 ] && tail -1 "$rd/hover.log" | grep -q 'daemon stopped' && pass=$((pass+1)) || { echo "FAIL r2: daemon exit 0, rc=$hrc"; fail=$((fail+1)); }
{ hr sleep & } 2>/dev/null; sleep 0.5; r1=$(cat "$rd/daemon.pid"); hr 0; hrc=$?
kill -0 "$r1" 2>/dev/null && [ $hrc = 0 ] && ok3=1 || ok3=
{ hr sleep "" --replace & } 2>/dev/null; sleep 1.5; r2=$(cat "$rd/daemon.pid")
[ -n "$ok3" ] && ! kill -0 "$r1" 2>/dev/null && [ "$r2" != "$r1" ] && kill -0 "$r2" 2>/dev/null && pass=$((pass+1)) || { echo "FAIL r3: single instance / --replace ($r1 -> $r2)"; fail=$((fail+1)); }
kill -TERM -- -"$r2" 2>/dev/null; sleep 0.3
sleep 30 & sp=$!; echo $sp >"$rd/daemon.pid"; hr 0 "" --replace
kill -0 $sp 2>/dev/null && pass=$((pass+1)) || { echo "FAIL r4: --replace killed a pid that is not hover-run.sh"; fail=$((fail+1)); }
kill $sp 2>/dev/null
echo '{}' >"$rd/DP-0.status.json"; echo '{}' >"$rd/DP-2.click.json"; : >"$gd/starts"; hr 1 0; hrc=$?
[ $hrc = 0 ] && [ ! -s "$gd/starts" ] && ! ls "$rd"/*.json >/dev/null 2>&1 && pass=$((pass+1)) || { echo "FAIL r5: HOVER=0 rc=$hrc, daemon started or tap files kept"; fail=$((fail+1)); }
# i1-i4: install.sh writes its block into ~/.config/i3/config.local of a temp HOME (repo copy without .git: no
# pull), never ~/.i3/config; i1 creates the file, i2 rerun idempotent, i3 symlinked file keeps the link and other
# lines, i4 an old block in ~/.i3/config is only warned about
ir=$gd/irepo; mkdir -p "$ir/scripts"; cp "$d/../install.sh" "$d/../config.toml" "$d/../compact.toml" "$ir"; cp -r "$d/../i3" "$ir"; cp "$d"/*.sh "$ir/scripts"
ih=$gd/ih; mkdir -p "$ih/.i3"; printf 'set $mod Mod4\nbindsym $mod+Return exec true\ninclude ~/.config/i3/config.local\n' >"$ih/.i3/config"; cp "$ih/.i3/config" "$gd/imain"
inst() { env -u XDG_CONFIG_HOME HOME=$ih "$ir/install.sh" --no-restart >"$gd/inst.out" 2>&1; }
ib() { grep -c '^# BEGIN custom_barista' "$1"; }
il=$ih/.config/i3/config.local
inst; irc=$?
[ $irc = 0 ] && [ -f "$il" ] && [ "$(ib "$il")" = 1 ] && grep -qx 'include ~/.i3/bars.conf' "$il" && ! grep -q "$ih" "$il" && cmp -s "$ih/.i3/config" "$gd/imain" \
  && [ ! -e "$ih/.config/i3/config" ] && [ -f "$ih/.i3/bars.conf" ] && pass=$((pass+1)) || { echo "FAIL i1: rc=$irc $(tail -3 "$gd/inst.out")"; fail=$((fail+1)); }
cp "$il" "$gd/il1"; inst; irc=$?
[ $irc = 0 ] && cmp -s "$il" "$gd/il1" && grep -q 'config.local already up to date' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i2: rerun rc=$irc not idempotent"; fail=$((fail+1)); }
{ echo 'bindsym $mod+v exec true'; echo '# BEGIN custom_barista'; echo "include /home/x/.i3/bars.conf"; echo '# END custom_barista'; echo 'bindsym $mod+m exec true'; } >"$gd/itarget"
rm "$il"; ln -s "$gd/itarget" "$il"; inst; irc=$?
[ $irc = 0 ] && [ -L "$il" ] && [ "$(readlink "$il")" = "$gd/itarget" ] && [ "$(ib "$gd/itarget")" = 1 ] && grep -qx 'include ~/.i3/bars.conf' "$gd/itarget" \
  && [ "$(head -1 "$gd/itarget")" = 'bindsym $mod+v exec true' ] && [ "$(tail -1 "$gd/itarget")" = 'bindsym $mod+m exec true' ] && cmp -s "$ih/.i3/config" "$gd/imain" \
  && pass=$((pass+1)) || { echo "FAIL i3: symlinked config.local rc=$irc $(ls -l "$il")"; fail=$((fail+1)); }
printf '# BEGIN custom_barista\ninclude /home/x/.i3/bars.conf\n# END custom_barista\n' >>"$ih/.i3/config"; cp "$ih/.i3/config" "$gd/imain"; inst; irc=$?
[ $irc = 0 ] && cmp -s "$ih/.i3/config" "$gd/imain" && grep -q 'still has an old custom_barista block' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i4: old block in ~/.i3/config rc=$irc"; fail=$((fail+1)); }
# i4b: step 3b writes the statusline.d tap conf (idempotent, shared script untouched)
mkdir -p "$ih/.claude/bin"; printf '#!/bin/bash\n# reads statusline.d\ninput=$(cat)\n' >"$ih/.claude/bin/claude-statusline"; cp "$ih/.claude/bin/claude-statusline" "$gd/isl"
inst; irc=$?; ic=$ih/.claude/statusline.d/10-custom_barista-rl-tap.conf; cp "$ic" "$gd/ic1" 2>/dev/null; inst
ic_ok=$(grep -cx "command=.*/scripts/claude-rl-tap.sh" "$ic")
[ $irc = 0 ] && [ "$ic_ok" = 1 ] && cmp -s "$ic" "$gd/ic1" && cmp -s "$ih/.claude/bin/claude-statusline" "$gd/isl" && pass=$((pass+1)) || { echo "FAIL i4b: tap conf rc=$irc"; fail=$((fail+1)); }
printf '# custom_barista: rate_limits tap\n' >>"$ih/.claude/bin/claude-statusline"; inst
grep -q 'old marker line still' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i4b: old marker warn missing"; fail=$((fail+1)); }
cp "$gd/isl" "$ih/.claude/bin/claude-statusline"; rm -f "$ic"; env -u XDG_CONFIG_HOME HOME=$ih "$ir/install.sh" --no-restart --dry-run >"$gd/inst.out" 2>&1
[ ! -e "$ic" ] && grep -q 'dry-run. write' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i4b: --dry-run wrote conf"; fail=$((fail+1)); }
printf '#!/bin/bash\ninput=$(cat)\n' >"$ih/.claude/bin/claude-statusline"; inst
[ ! -e "$ic" ] && grep -q 'no statusline.d support' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i4b: conf written without statusline.d support"; fail=$((fail+1)); }
cp "$gd/isl" "$ih/.claude/bin/claude-statusline"; cp -r "$ir" "$gd/i r"; env -u XDG_CONFIG_HOME HOME=$ih "$gd/i r/install.sh" --no-restart >"$gd/inst.out" 2>&1
[ ! -e "$ic" ] && grep -q 'has whitespace' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i4b: conf written for REPO with whitespace"; fail=$((fail+1)); }
rm -rf "$gd/i r"; inst
# i7: install.sh warns when the "/" fill bar's max_value is over 5 % off used + avail of / (fake df: INSTALL_DF)
i7() { INSTALL_DF=$1 env -u XDG_CONFIG_HOME HOME=$ih "$ir/install.sh" --no-restart --dry-run >"$gd/inst.out" 2>&1; }
sed -i 's/max_value:[0-9]*/max_value:1867000000000/' "$ir/config.toml"
printf 'Used Avail\n1195012272128 672281620480\n' >"$gd/df_fit"; printf 'Used Avail\n1000000000000 3000000000000\n' >"$gd/df_off"
i7 "$gd/df_fit"; irc=$?
[ $irc = 0 ] && ! grep -q 'max_value' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i7: right max_value rc=$irc"; fail=$((fail+1)); }
i7 "$gd/df_off"; irc=$?
[ $irc = 0 ] && grep -qF "WARN: DISK2: $ir/config.toml has max_value:1867000000000 for the / fill bar" "$gd/inst.out" && grep -qF 'set max_value:4000000000000 ' "$gd/inst.out" \
  && pass=$((pass+1)) || { echo "FAIL i7: wrong max_value not named rc=$irc"; fail=$((fail+1)); }
# the 5 % limit (4.9 % silent, 5.1 % warns) and a max_value bigger than the disk
for r in 963000000000:0 968000000000:1 700000000000:1; do
  printf 'Used Avail\n1000000000000 %s\n' "${r%:*}" >"$gd/df_lim"; i7 "$gd/df_lim"; irc=$?; n=$(grep -c "set max_value:$((1000000000000 + ${r%:*})) " "$gd/inst.out")
  [ $irc = 0 ] && [ "$n" = "${r#*:}" ] && pass=$((pass+1)) || { echo "FAIL i7: avail ${r%:*} rc=$irc warnings=$n (want ${r#*:})"; fail=$((fail+1)); }
done
for f in "$gd/nodf" "$t/disk2/df_bad"; do i7 "$f"; irc=$?
  [ $irc = 0 ] && ! grep -q 'max_value' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i7: unusable df $f rc=$irc"; fail=$((fail+1)); }; done
sed -i 's/,max_value:[0-9]*//' "$ir/config.toml"; i7 "$gd/df_off"; irc=$?
[ $irc = 0 ] && ! grep -q 'max_value' "$gd/inst.out" && pass=$((pass+1)) || { echo "FAIL i7: missing max_value rc=$irc"; fail=$((fail+1)); }
# i5: a Win+i binding outside our block (config.local) -> rc 1, clear message, files untouched; i6: BEGIN without END -> rc 1, file unchanged
cp "$ih/.i3/config" "$gd/imain"; cp -L "$il" "$gd/il5"; cp "$ih/.i3/bars.conf" "$gd/bars5"; rm -f "$il"; cp "$gd/il5" "$il"
sed -i '1i bindsym $mod+i exec true' "$il"; cp "$il" "$gd/il5b"; inst; irc=$?
[ $irc = 1 ] && grep -q 'Win+i is already bound' "$gd/inst.out" && ! grep -q 'Duplicate' "$gd/inst.out" && cmp -s "$il" "$gd/il5b" && cmp -s "$ih/.i3/bars.conf" "$gd/bars5" && cmp -s "$ih/.i3/config" "$gd/imain" \
  && pass=$((pass+1)) || { echo "FAIL i5: duplicate Win+i rc=$irc $(tail -2 "$gd/inst.out")"; fail=$((fail+1)); }
printf 'bindsym $mod+v exec true\n# BEGIN custom_barista\ninclude /x\nbindsym $mod+m exec true\n' >"$gd/il6"; cp "$gd/il6" "$gd/il6b"; printf 'x\n' >"$gd/blk6"
"$ir/scripts/i3block.sh" "$gd/il6" "$gd/blk6" >"$gd/i6.out" 2>&1; irc=$?
[ $irc = 1 ] && cmp -s "$gd/il6" "$gd/il6b" && grep -q 'without' "$gd/i6.out" && pass=$((pass+1)) || { echo "FAIL i6: BEGIN without END rc=$irc"; fail=$((fail+1)); }
# reboot-needed.sh (rb1-rb6): fixtures in testdata/reboot, log stamps read as UTC
R=$t/reboot; rb() { TZ=UTC UNAME_R=7.3.5-arch1-1 MODULES_DIR=${MODULES_DIR:-$R/modules/none} PACMAN_LOG=$R/pacman.log INSTALLED_KVER=7.3.6 "$d/reboot-needed.sh" "$@"; }
b() { date -u -d "$1" +%s; }
export SESSION_START=$(b 2026-11-27T12:00:00)
check rb1 "$(BTIME=$(b 2026-11-27T09:00:00) rb)" "reboot: kernel 7.3.5→7.3.6" Critical
check rb2 "$(BTIME=$(b 2026-11-27T09:00:00) MODULES_DIR=$R/modules/7.3.6-arch1-1 rb)" "reboot" Warning
check rb3 "$(BTIME=$(b 2026-11-27T11:30:00) SESSION_START=$(b 2026-11-27T09:30:00) MODULES_DIR=$R/modules/7.3.6-arch1-1 rb)" "relogin" Info
o=$(BTIME=$(b 2026-11-27T11:30:00) MODULES_DIR=$R/modules/7.3.6-arch1-1 rb); [ "$(jq -r .text <<<"$o")" = "" ] && jq -e . <<<"$o" >/dev/null && pass=$((pass+1)) || { echo "FAIL rb4: not hidden"; fail=$((fail+1)); }
o=$(BTIME=$(b 2026-11-27T09:00:00) SESSION_START=$(b 2026-11-27T09:00:00) rb list); grep -q '^  linux-firmware (3 pkgs) 1-1→1-2$' <<<"$o" && grep -q '^  mesa 1-1→1-2$' <<<"$o" && grep -q '^Need relogin:' <<<"$o" && grep -q 'mesa 1-1' <<<"$o" && ! grep -q 'vim\|systemd-libs\|nvidia' <<<"$o" && pass=$((pass+1)) || { echo "FAIL rb5: list"; fail=$((fail+1)); }
o=$(BTIME=$(b 2026-11-20T00:00:00) SESSION_START=$(b 2026-11-27T09:00:00) LIST_MAX=4 rb list); [ "$(wc -l <<<"$o")" = 4 ] && tail -1 <<<"$o" | grep -q '^  +[0-9]* more$' && grep -q '^Need reboot:' <<<"$o" && pass=$((pass+1)) || { echo "FAIL rb7: cap"; fail=$((fail+1)); }
check rb6 "$(BTIME=x rb)" "REBOOT ERR" Critical
unset SESSION_START
# runner-queue.sh (rq1-rq29): fixtures in testdata/runner, no systemd/network; NOW fixed; c = 4
Q=$t/runner; RN=1795003200; rqd=$(mktemp -d -p "$gd"); qc=$rqd/q.json; printf 'tok\n' >"$rqd/tok"; chmod 600 "$rqd/tok"
rq() { RUNNER_CONFIG=${RC:-$Q/config.toml} UNIT_STATE=${US:-active} JOURNAL_FILE=${JF-$Q/journal_ok} QUEUE_CACHE=${QC:-$qc} TOKEN_FILE=${TF:-$rqd/tok} PROJECTS_FILE=${PF:-$Q/projects} NOW=$RN NO_REFRESH=${NR-1} API_DIR=${API:-} LIST_MAX=${LM:-8} "$d/runner-queue.sh" "$@"; }
qcache() { # ts_ok age, err, pending count, oldest pending age (s)
  jq -nc --argjson n "$RN" --argjson a "$1" --arg e "$2" --argjson c "$3" --argjson o "$4" '{ts:($n-$a),ts_ok:($n-$a),err:(if $e=="" then null else $e end),running:[],ignored:0,
    pending:[range(0;$c)|{project:"grp/proj",ref:"main",name:"build",created:($n-$o+.),url:"https://gitlab.example/grp/proj/-/jobs/1"}]}' >"$qc"; }
sl="  "; dm='<span foreground="#777777">+?</span>'
qcache 10 "" 0 0; o4=$(rq); check rq4 "$o4" "0/4  +0" Info
check rq1 "$(RC=$rqd/none rq)" "" ""; o1=$(RC=$rqd/none rq)
o2=$(US=failed rq); check rq2 "$o2" "ERR    " Critical
o3=$(US=inactive rq); check rq3 "$o3" "off    " Info
o5=$(JF=$Q/journal_b2 rq); check rq5 "$o5" "2/4  +0" Good
qcache 10 "" 3 60; o6=$(JF=$Q/journal_b2 rq); check rq6 "$o6" "2/4  +3" Warning
qcache 10 "" 1 1200; o7=$(rq); check rq7 "$o7" "0/4  +1" Critical
qcache 10 "" 0 0; o8=$(JF=$Q/journal_net rq); check rq8 "$o8" "0/4 net" Warning
o9=$(JF=$Q/journal_b3 rq); check rq9 "$o9" "3/4  +0" Good
qcache 10 auth 0 0; o10=$(rq); check rq10 "$o10" "0/4  +?" Info
grep -q "foreground=\"#777777\">+?</span>" <<<"$(jq -r .text <<<"$o10")" && pass=$((pass+1)) || { echo "FAIL rq10: +? not dim"; fail=$((fail+1)); }
qcache 360 "" 0 0; o11=$(rq); check rq11 "$o11" "0/4  +?" Info
qcache 10 "" 0 0; o12=$(TF=$rqd/none PF=$rqd/none rq); check rq12 "$o12" "0/4" Info
chmod 644 "$rqd/tok"; o13=$(rq); check rq13 "$o13" "0/4  +?" Info; chmod 600 "$rqd/tok"
qcache 10 "" 150 60; o14=$(rq); check rq14 "$o14" "0/4 +99" Warning
# rq15/16: refresh from API fixtures (2 projects: 1 pending, 1 own + 1 foreign running); 401 -> err auth
rm -f "$qc"; API=$Q/api rq refresh
[ "$(jq -c '[.err,(.pending|length),(.running|length),.running[0].project,.pending[0].created]' "$qc" 2>/dev/null)" = '[null,1,1,"grp/proj",1795773600]' ] && pass=$((pass+1)) || { echo "FAIL rq15: refresh cache $(head -c 200 "$qc")"; fail=$((fail+1)); }
rm -f "$qc"; API=$Q/api401 rq refresh
[ "$(jq -r .err "$qc" 2>/dev/null)" = auth ] && pass=$((pass+1)) || { echo "FAIL rq16: 401 -> err auth"; fail=$((fail+1)); }
# rq30: private values stay out of argv: fake curl/jq log their argv; project path, token, job/ref names must not appear (curl config on stdin, jq via files/env)
fb=$rqd/fakebin; mkdir -p "$fb"; rj=$(command -v jq)
printf '#!/bin/sh\nprintf "curl %%s\\n" "$*" >>"$ARGV_LOG"\nwhile [ $# -gt 0 ]; do [ "$1" = -o ] && o=$2; shift; done\ncat >/dev/null; cp "$FIX" "$o"; printf 200\n' >"$fb/curl"
printf '#!/bin/sh\nprintf "jq %%s\\n" "$*" >>"$ARGV_LOG"\nexec %s "$@"\n' "$rj" >"$fb/jq"; chmod +x "$fb/curl" "$fb/jq"
printf 'zzsecret/grp/proj\n' >"$rqd/pf30"; printf 'TESTTOK-rq30\n' >"$rqd/tok30"; chmod 600 "$rqd/tok30"; qcache 10 "" 2 60; : >"$rqd/argv.log"
PATH=$fb:$PATH ARGV_LOG=$rqd/argv.log FIX=$Q/api/1.json TF=$rqd/tok30 PF=$rqd/pf30 JF=$Q/journal_ok NR= API= rq refresh
[ "$(grep -c '^curl ' "$rqd/argv.log")" -ge 1 ] && [ "$(grep -c '^jq ' "$rqd/argv.log")" -ge 2 ] && ! grep -Eq 'zzsecret|TESTTOK|grp/proj|foreign|build|main|gitlab\.example' "$rqd/argv.log" && [ "$(jq -r '.pending[0].name' "$qc" 2>/dev/null)" = build ] && pass=$((pass+1)) || { echo "FAIL rq30: private value in argv or refresh broken: $(head -c 300 "$rqd/argv.log")"; fail=$((fail+1)); }
# rq21: missing cache dir + refresh not disabled -> the bar run spawns the refresh (lock in a fresh 700 dir), cache file 600; rq22: 5xx -> err net; rq23: empty ids skipped
qcold=$rqd/cold/q.json; o=$(QC=$qcold NR= API=$Q/api rq); jq -e . >/dev/null 2>&1 <<<"$o" || { echo "FAIL rq21: cold json"; fail=$((fail+1)); }
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -s "$qcold" ] && break; sleep 0.3; done
[ "$(jq -r .err "$qcold" 2>/dev/null)" = null ] && [ "$(stat -c %a "$qcold" 2>/dev/null)" = 600 ] && [ "$(stat -c %a "$rqd/cold" 2>/dev/null)" = 700 ] && pass=$((pass+1)) || { echo "FAIL rq21: refresh did not run or modes $(stat -c %a "$qcold" "$rqd/cold" 2>&1 | tr '\n' ' ')"; fail=$((fail+1)); }
rm -f "$qc"; API=$Q/api500 rq refresh
[ "$(jq -r .err "$qc" 2>/dev/null)" = net ] && jq -e . "$qc" >/dev/null 2>&1 && pass=$((pass+1)) || { echo "FAIL rq22: 500 -> err net"; fail=$((fail+1)); }
printf '\n# none\n' >"$rqd/noproj"; rm -f "$qc"; PF=$rqd/noproj API=$Q/api rq refresh
[ "$(jq -c '[.err,(.pending|length)]' "$qc" 2>/dev/null)" = '[null,0]' ] && pass=$((pass+1)) || { echo "FAIL rq23: empty projects file"; fail=$((fail+1)); }
# rq24-28: projects from the runner log (real ANSI format) + optional file: log-only, file-only, both/dedupe, cap 10, none
rqp() { rm -f "$qc" "${qc%.json}.projects"; ( export "$@" API=$Q/api; rq refresh ); jq -c '.projects' "$qc" 2>/dev/null; }
[ "$(rqp JF=$Q/journal_repos PF=$rqd/none)" = '["pipocavsobake/old","pipocavsobake/sub/deep","pipocavsobake/data_zentrum"]' ] && pass=$((pass+1)) || { echo "FAIL rq24: log-only projects"; fail=$((fail+1)); }
[ "$(rqp PF=$Q/projects)" = '["1","2"]' ] && pass=$((pass+1)) || { echo "FAIL rq25: file-only projects"; fail=$((fail+1)); }
printf 'pipocavsobake/old\n7\n' >"$rqd/pf2"
[ "$(rqp JF=$Q/journal_repos PF=$rqd/pf2)" = '["pipocavsobake/old","7","pipocavsobake/sub/deep","pipocavsobake/data_zentrum"]' ] && pass=$((pass+1)) || { echo "FAIL rq26: both/dedupe projects"; fail=$((fail+1)); }
o=$(rqp JF=$Q/journal_repos12 PF=$Q/projects); [ "$(jq -c 'length' <<<"$o")" = 10 ] && [ "$(jq -r '.[0],.[2],.[9]' <<<"$o" | tr '\n' ' ')" = "1 pipocavsobake/p12 pipocavsobake/p5 " ] && [ "$(wc -l <"${qc%.json}.projects")" = 10 ] && [ "$(jq .ignored "$qc")" = 2 ] && pass=$((pass+1)) || { echo "FAIL rq27: cap 10: $o"; fail=$((fail+1)); }
o=$(rqp PF=$rqd/none); [ "$o" = '[]' ] && o=$(PF=$rqd/none rq list) && grep -q '^Pending: no project list' <<<"$o" && o=$(PF=$rqd/none rq) && jq -e . >/dev/null 2>&1 <<<"$o" && grep -q '^0/4' <<<"$(jq -r .text <<<"$o")" && pass=$((pass+1)) || { echo "FAIL rq28: no projects"; fail=$((fail+1)); }
# rq31-33: auto_scan keeps the old .projects on an empty journal, a failed journalctl and a timed-out one
: >"$rqd/journal_empty"; printf 'keep/me\n' >"${qc%.json}.projects"
rqk() { ( export "$@" API=$Q/api; rq refresh ); cat "${qc%.json}.projects" 2>/dev/null; }
[ "$(rqk JF=$rqd/journal_empty PF=$rqd/none)" = keep/me ] && pass=$((pass+1)) || { echo "FAIL rq31: empty journal drops list"; fail=$((fail+1)); }
[ "$(rqk JF=$rqd/nonexistent PF=$rqd/none)" = keep/me ] && pass=$((pass+1)) || { echo "FAIL rq32: failed journalctl drops list"; fail=$((fail+1)); }
fj=$rqd/fakej; mkdir -p "$fj"; printf "#!/bin/sh\\nsleep 5\\n" >"$fj/journalctl"; chmod +x "$fj/journalctl"
[ "$(PATH=$fj:$PATH SCAN_TIMEOUT=1 rqk JF= PF=$rqd/none)" = keep/me ] && pass=$((pass+1)) || { echo "FAIL rq33: timed-out journalctl drops list"; fail=$((fail+1)); }
rm -f "${qc%.json}.projects" "$fj/journalctl"
# rq29: log-found projects make the hover and bar leave the "no project list" state without a file
rm -f "$qc"; printf 'pipocavsobake/old\n' >"${qc%.json}.projects"; qcache 10 "" 3 60; o=$(PF=$rqd/none rq list); ! grep -q 'no project list' <<<"$o" && grep -q '^Pending 3' <<<"$o" && jq -e . >/dev/null 2>&1 <<<"$(PF=$rqd/none rq)" && pass=$((pass+1)) || { echo "FAIL rq29: auto list in hover"; fail=$((fail+1)); }
rm -f "${qc%.json}.projects"
# rq17: every output above is valid json; rq18: fixed width
ok=1; for v in "$o1" "$o2" "$o3" "$o4" "$o5" "$o6" "$o7" "$o8" "$o9" "$o10" "$o11" "$o12" "$o13" "$o14"; do jq -e . >/dev/null 2>&1 <<<"$v" || ok=; done
o=$(RC=$rqd/none rq); jq -e . >/dev/null 2>&1 <<<"$o" && [ -n "$ok" ] && pass=$((pass+1)) || { echo "FAIL rq17: invalid json"; fail=$((fail+1)); }
rqw=$(for v in "$o2" "$o3" "$o4" "$o5" "$o6" "$o7" "$o8" "$o9" "$o10" "$o11" "$o13" "$o14"; do len "$v"; done | sort -u)
[ "$rqw" = 7 ] && [ "$(len "$o12")" = 3 ] && pass=$((pass+1)) || { echo "FAIL rq18: widths '$rqw'"; fail=$((fail+1)); }
# rq19: list capped at LIST_MAX lines, last line "+N more" (headers count); rq19b statuses; rq19c script error -> RUN ERR json; rq19d open
qcache 10 "" 12 600; o=$(rq list)
[ "$(wc -l <<<"$o")" = 8 ] && tail -1 <<<"$o" | grep -qx '  +7 more' && grep -q '^Pending 12 (API, 10s ago):' <<<"$o" && grep -q '^  grp/proj  *main  *build  *[0-9]*[smh]$' <<<"$o" && pass=$((pass+1)) || { echo "FAIL rq19: list $(wc -l <<<"$o") lines: $(tail -2 <<<"$o")"; fail=$((fail+1)); }
o=$(TF=$rqd/none rq list); grep -q '^Pending: no token' <<<"$o" && grep -qx 'Running 0/4' <<<"$o" && pass=$((pass+1)) || { echo "FAIL rq19b: no-token list"; fail=$((fail+1)); }
qcache 10 "" 0 0; o=$(rq list); grep -qx 'Running 0/4' <<<"$o" && grep -qx 'Pending 0 (API, 10s ago)' <<<"$o" && pass=$((pass+1)) || { echo "FAIL rq19f: idle headers: $o"; fail=$((fail+1)); }
o=$(PF=$rqd/none rq list); grep -q '^Pending: no project list' <<<"$o" && ! grep -q 'no token' <<<"$o" && pass=$((pass+1)) || { echo "FAIL rq19d: no-projects list"; fail=$((fail+1)); }
o=$(JF=$Q/journal_b2 rq | jq -r .text); grep -q '^2/4' <<<"$o" && grep -q $'\x1b' "$Q/journal_b2" && pass=$((pass+1)) || { echo "FAIL rq19e: ANSI inside builds= field"; fail=$((fail+1)); }
o=$(LM=20 JF=$Q/journal_jobs TF=$rqd/none rq list); grep -q 'grp/proj12 *job 12' <<<"$o" && ! grep -q 'job 1$' <<<"$o" && pass=$((pass+1)) || { echo "FAIL rq19c: journal running rows"; fail=$((fail+1)); }
o=$(PATH=/nonexistent /bin/bash "$d/runner-queue.sh" 2>/dev/null); jq -e '.state == "Critical"' >/dev/null 2>&1 <<<"$o" && pass=$((pass+1)) || { echo "FAIL rq19d: error path json: $o"; fail=$((fail+1)); }
qcache 10 "" 2 600; printf '#!/bin/sh\necho "$1" >"%s/opened"\n' "$rqd" >"$rqd/opencmd"; chmod +x "$rqd/opencmd"; OPEN_CMD=$rqd/opencmd rq open; sleep 0.3
[ "$(cat "$rqd/opened" 2>/dev/null)" = https://gitlab.example/grp/proj/-/jobs/1 ] && pass=$((pass+1)) || { echo "FAIL rq19e: open"; fail=$((fail+1)); }
# rq20: explain text, key map; no token in the repo-side output
o=$(EXPLAIN_DRY=1 "$d/explain.sh" runner); [ "$(wc -l <<<"$o")" -le 11 ] && grep -q 'GitLab runner' <<<"$o" && grep -q '^key = "runner"' "$d/hover/keys.toml" && pass=$((pass+1)) || { echo "FAIL rq20: explain runner"; fail=$((fail+1)); }
# monitor-ddc.sh (d1-d19): fake ddcutil/xrandr in testdata/ddc, never a real monitor; DDC_NOW fixed, no signals
D=$t/ddc; B=$'\U000F00E0'; C=$'\U000F00DF'; mkdir -p "$gd/drm/card1-DP-1" "$gd/drm/card1-DP-2"; : >"$gd/i2c-0"
for p in "DP-1 dp0" "DP-2 dp2"; do set -- $p; sed 's/../\\x&/g' "$D/edid-$2.hex" | xargs -0 printf >"$gd/drm/card1-$1/edid"; done
nd() { sd=$(mktemp -d -p "$gd"); : >"$sd/log"; }
dx() { DDC_STATE_DIR=$sd DDC_CMD=${DC:-$D/ddcutil} XRANDR_CMD=$D/xrandr FAKE_XRANDR=${FXR:-$D/xrandr.txt} FAKE_DETECT=${FDET:-$D/detect.txt} FAKE_LOG=$sd/log DRM_DIR=$gd/drm DDC_I2C_GLOB=$gd/i2c-* DDC_SIGNAL=0 DDC_NOW=${DN:-1000000} "$d/monitor-ddc.sh" "$@"; }
ms() { printf '%s\n' bus=3 model=MSI read_ts=1000000 try_ts=1000000 read_err=0 "$@" >"$sd/${CN:-DP-0}.state"; }  # state fixture, later keys win
dwait() { local i; for i in $(seq 100); do grep -q "${1:-setvcp}" "$sd/log" && break; sleep 0.1; done; sleep 0.1; for i in $(seq 100); do flock -n "$sd/${CN:-DP-0}.worker.lock" true && break; sleep 0.1; done; }
sv() { grep "^$1=" "$sd/DP-0.state" | tail -1 | cut -d= -f2; }
nd; ms bright=93 contrast=28; check d1 "$(dx DP-0 bright)" " $B 93" Idle; check d1c "$(dx DP-0 contrast)" " $C 28" Idle
w=; for v in 0 5 93 100 ""; do nd; ms bright=$v; w+=$(len "$(dx DP-0 bright)"); done; [ "$w" = 55555 ] && pass=$((pass+1)) || { echo "FAIL d2: widths $w"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28 read_err=1; check d3 "$(dx DP-0 bright)" " $B 93" Info
nd; ms bright=93 contrast=28 read_ts=$((1000000-301)) try_ts=1000000; check d3b "$(dx DP-0 bright)" " $B 93" Info
nd; check d4 "$(dx DP-0 bright)" " $B --" Info; dwait getvcp; grep -q getvcp "$sd/log" && pass=$((pass+1)) || { echo "FAIL d4: no background refresh"; fail=$((fail+1)); }
nd; ms bright=60 contrast=28 werr_bright=1; check d5 "$(dx DP-0 bright)" " $B 60" Critical; check d5c "$(dx DP-0 contrast)" " $C 28" Idle
nd; DC=/nonexistent DDC_FG=1 dx DP-0 refresh; [ "$(sv hidden)" = no-ddcutil ] && [ "$(DC=/nonexistent dx DP-0 bright)" = '{"text":""}' ] && pass=$((pass+1)) || { echo "FAIL d6: no ddcutil"; fail=$((fail+1)); }
nd; FXR=$D/xrandr_nodp2.txt DDC_FG=1 dx DP-2 refresh; [ "$(grep '^hidden=' "$sd/DP-2.state")" = hidden=disconnected ] && [ "$(FXR=$D/xrandr_nodp2.txt dx DP-2 bright)" = '{"text":""}' ] && pass=$((pass+1)) || { echo "FAIL d7: disconnected"; fail=$((fail+1)); }
nd; ms bright=93; dx DP-0 bright up; dwait; a=$(sv bright); dx DP-0 bright up; dwait; [ "$a $(sv bright)" = "98 100" ] || { echo "FAIL d8: up $a $(sv bright)"; fail=$((fail+1)); }
nd; ms bright=3; dx DP-0 bright down; b=$(sv bright); nd; ms bright=; dx DP-0 bright up; sleep 0.5
[ "$b" = 0 ] && [ -z "$(sv bright)" ] && ! grep -q setvcp "$sd/log" && pass=$((pass+1)) || { echo "FAIL d8: down/unknown ($b)"; fail=$((fail+1)); }
nd; ms bright=50 contrast=40; s0=$EPOCHREALTIME; FAKE_SLEEP=2 dx DP-0 bright up; s1=$EPOCHREALTIME
[ "$(echo "($s1 - $s0) < 0.3" | bc -l)" = 1 ] && ! grep -q setvcp "$sd/log" && pass=$((pass+1)) || { echo "FAIL d9: scroll not instant"; fail=$((fail+1)); }
sleep 3; dwait
nd; ms bright=50 contrast=40; for _ in 1 2 3 4 5 6; do FAKE_SLEEP=0.4 dx DP-0 bright up; done; dwait
n=$(grep -c 'setvcp 10' "$sd/log"); [ "$n" -ge 1 ] && [ "$n" -le 3 ] && grep 'setvcp 10' "$sd/log" | tail -1 | grep -q ' 80$' && pass=$((pass+1)) || { echo "FAIL d10: $n setvcp, last $(tail -1 "$sd/log")"; fail=$((fail+1)); }
[ "$(grep setvcp "$sd/log" | grep -vc -- '--bus 3 --noverify --sleep-multiplier .1')" = 0 ] && ! grep -q 'setvcp 12' "$sd/log" && pass=$((pass+1)) || { echo "FAIL d11: setvcp args"; fail=$((fail+1)); }
nd; ms bright=93 contrast=40; dx DP-0 contrast down; dwait; [ "$(grep -c setvcp "$sd/log")" = 1 ] && grep -q 'setvcp 12 35$' "$sd/log" && pass=$((pass+1)) || { echo "FAIL d12: $(grep setvcp "$sd/log")"; fail=$((fail+1)); }
nd; DDC_FG=1 dx DP-0 refresh; r0=$(sv bus); nd; CN=DP-2 DDC_FG=1 dx DP-2 refresh; r2=$(grep "^bus=" "$sd/DP-2.state")
nd; FDET=$D/detect_swapped.txt DDC_FG=1 dx DP-0 refresh
[ "$r0" = 3 ] && [ "$r2" = bus=4 ] && [ "$(sv bus)" = 4 ] && [ "$(sv drm)" = card1-DP-1 ] && pass=$((pass+1)) || { echo "FAIL d13: buses $r0 $r2 $(sv bus)"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28 read_ts=1 try_ts=1; ( FAKE_SLEEP=0.6 FAKE_BRIGHT=10 DDC_FG=1 dx DP-0 refresh ) & sleep 0.2; dx DP-0 bright up; wait; dwait
[ "$(sv bright)" = 98 ] && grep -q "setvcp 10 98$" "$sd/log" && pass=$((pass+1)) || { echo "FAIL d14: wanted value overwritten or not applied ($(sv bright))"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28 read_ts=1 try_ts=1; FAKE_GET_FAIL=1 DDC_FG=1 dx DP-0 refresh; [ "$(sv read_err)" = 1 ] && [ "$(sv bright)" = 93 ] && jq -e '.state == "Info"' >/dev/null <<<"$(dx DP-0 bright)" && pass=$((pass+1)) || { echo "FAIL d15: read failure"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28 seq=7; dx DP-0 bright up; dwait; lg=$sd/DP-0.log; [ "$(grep -c ' DP-0 setvcp 10 98 seq=8 rc=0$' "$lg")" = 1 ] && [ "$(stat -c %a "$lg")" = 600 ] && pass=$((pass+1)) || { echo "FAIL d21: setvcp log: $(cat "$lg" 2>&1)"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28 read_ts=1 try_ts=1; FAKE_BRIGHT=80 DDC_FG=1 dx DP-0 refresh; lg=$sd/DP-0.log; grep -q ' DP-0 external bright expected=93 read=80$' "$lg" && ! grep -q external.*contrast "$lg" && pass=$((pass+1)) || { echo "FAIL d21b: external log"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28 read_ts=1 try_ts=1; DDC_FG=1 dx DP-0 refresh; [ ! -e "$sd/DP-0.log" ] && pass=$((pass+1)) || { echo "FAIL d21c: log on equal read"; fail=$((fail+1)); }
nd; seq 1 250 >"$sd/DP-0.log"; ms bright=93 contrast=28 read_ts=1 try_ts=1; FAKE_BRIGHT=80 DDC_FG=1 dx DP-0 refresh; [ "$(wc -l <"$sd/DP-0.log")" = 200 ] && [ "$(stat -c %a "$sd/DP-0.log")" = 600 ] && tail -1 "$sd/DP-0.log" | grep -q external && pass=$((pass+1)) || { echo "FAIL d21d: log cap"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28; FAKE_SET_FAIL=1 dx DP-0 bright down; dwait; o=$(dx DP-0 bright); check d16 "$o" " $B 88" Critical; DDC_FG=1 FAKE_BRIGHT=88 dx DP-0 refresh; check d16b "$(dx DP-0 bright)" " $B 88" Idle
nd; cn=$(grep -c 'monitor-ddc.sh DP-0' "$d/../config.toml"); [ "$cn" -gt 0 ] && [ "$(grep -c 'monitor-ddc.sh DP-2' "$d/../compact.toml")" = "$cn" ] && ! grep -q 'monitor-ddc.sh DP-0' "$d/../compact.toml" && ! grep -q 'monitor-ddc.sh DP-2' "$d/../config.toml" && pass=$((pass+1)) || { echo "FAIL d17: connector mapping"; fail=$((fail+1)); }
python3 - "$d/.." <<'PY' && pass=$((pass+1)) || { echo "FAIL d18: explain keys"; fail=$((fail+1)); }
import sys; sys.path.insert(0, sys.argv[1] + "/scripts/hover"); import layout
for cfg, k in (("config.toml", "ddc-DP-0"), ("compact.toml", "ddc-DP-2")):
    ks = list(layout.explain_keys(f"{sys.argv[1]}/{cfg}").values())
    assert ks.count(k) == 2, (cfg, ks)
PY
nd; ms bright=93 contrast=28 model="MSI G281UV"; o=$(DDC_STATE_DIR=$sd "$d/explain.sh" ddc-DP-0); [ "$(wc -l <<<"$o")" -le 6 ] && grep -q 'MSI G281UV on DP-0' <<<"$o" && pass=$((pass+1)) || { echo "FAIL d18b: explain text"; fail=$((fail+1)); }
nd; ms bright=93 contrast=28; ts=(); for _ in 1 2 3 4 5; do s0=$EPOCHREALTIME; dx DP-0 bright >/dev/null; ts+=($(echo "($EPOCHREALTIME - $s0) * 1000 / 1" | bc)); done
[ "$(printf '%s\n' "${ts[@]}" | sort -n | sed -n 3p)" -lt 50 ] && pass=$((pass+1)) || { echo "FAIL d19: render ${ts[*]} ms"; fail=$((fail+1)); }
# d20: detect serialised + cached across connectors (30 s), refreshed after, failed detect not cached
nd; (DDC_FG=1 dx DP-0 refresh; DDC_FG=1 dx DP-2 refresh) >/dev/null 2>&1; [ "$(grep -c 'detect --terse' "$sd/log")" = 1 ] && [ "$(head -n1 "$sd/detect.out")" = 1000000 ] && pass=$((pass+1)) || { echo "FAIL d20: detect cache reuse"; fail=$((fail+1)); }
DN=1000029 DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1; rm -f "$sd/DP-0.state"; DN=1000029 DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1; [ "$(grep -c 'detect --terse' "$sd/log")" = 1 ] && pass=$((pass+1)) || { echo "FAIL d20b: cache <30 s"; fail=$((fail+1)); }
rm -f "$sd/DP-0.state"; DN=1000030 DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1; [ "$(grep -c 'detect --terse' "$sd/log")" = 2 ] && [ "$(head -n1 "$sd/detect.out")" = 1000030 ] && pass=$((pass+1)) || { echo "FAIL d20c: refresh after 30 s"; fail=$((fail+1)); }
nd; FAKE_DETECT_FAIL=1 DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1; [ ! -e "$sd/detect.out" ] && pass=$((pass+1)) || { echo "FAIL d20d: failed detect cached"; fail=$((fail+1)); }
nd; (FAKE_DSLEEP=1 DDC_FG=1 dx DP-0 refresh & FAKE_DSLEEP=1 DDC_FG=1 dx DP-2 refresh & wait) >/dev/null 2>&1; [ "$(grep -c 'detect --terse' "$sd/log")" = 1 ] && pass=$((pass+1)) || { echo "FAIL d20e: concurrent detect not serialised"; fail=$((fail+1)); }
nd; ms bus= resolve_ts=999000; (flock 9; sleep 3) 9>"$sd/detect.lock" & sleep 0.3; DDC_DETECT_WAIT=1 DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1; [ "$(sv hidden)" != no-ddc ] && [ "$(sv resolve_ts)" = 999000 ] && ! grep -q 'detect --terse' "$sd/log" && pass=$((pass+1)) || { echo "FAIL d20f: detect lock timeout hid/stamped ($(sv hidden) $(sv resolve_ts))"; fail=$((fail+1)); }
wait
nd; echo connected >"$gd/drm/card1-DP-1/status"; DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1; echo connected >"$gd/drm/card1-DP-2/status"; DDC_FG=1 dx DP-2 refresh >/dev/null 2>&1; rm -f "$gd"/drm/card*/status
[ "$(grep -c 'detect --terse' "$sd/log")" = 2 ] && [ "$(head -n1 "$sd/detect.out")" = "1000000 card1-DP-1,card1-DP-2" ] && pass=$((pass+1)) || { echo "FAIL d20g: hotplug key not re-detecting"; fail=$((fail+1)); }
nd; ms bright=98 abright=93 contrast=28 read_ts=1 try_ts=1; FAKE_BRIGHT=93 FAKE_CONTRAST=30 DDC_FG=1 dx DP-0 refresh; dwait
[ "$(sv bright)" = 98 ] && [ "$(sv abright)" = 93 ] && [ "$(sv contrast)" = 30 ] && pass=$((pass+1)) || { echo "FAIL d14b: pending value reverted ($(sv bright) $(sv abright) $(sv contrast))"; fail=$((fail+1)); }
nd; ms bright=98 abright=93 werr_bright=1 contrast=28; FAKE_GET_FAIL=1 DDC_FG=1 dx DP-0 refresh
[ -z "$(sv bus)" ] && [ "$(sv resolve_ts)" = 1000000 ] && [ -z "$(sv abright)" ] && [ "$(sv werr_bright)" = 0 ] && pass=$((pass+1)) || { echo "FAIL d20: bus reset (bus=$(sv bus) rts=$(sv resolve_ts) a=$(sv abright))"; fail=$((fail+1)); }
dx DP-0 bright >/dev/null; sleep 0.3; ! grep -q detect "$sd/log" && pass=$((pass+1)) || { echo "FAIL d20b: detect right after standby"; fail=$((fail+1)); }
DDC_FG=1 dx DP-0 refresh; [ "$(sv bus)" = 3 ] && [ "$(sv read_err)" = 0 ] && pass=$((pass+1)) || { echo "FAIL d20c: no re-resolve ($(sv bus))"; fail=$((fail+1)); }
# hover: a ddc- key is re-read on every popup, other keys stay cached
DISPLAY="" python3 - "$d" "$gd" <<'PY' && pass=$((pass+1)) || { echo "FAIL h-ddc: hover ddc- text not re-read"; fail=$((fail+1)); }
import importlib.util, os, sys
d, gd = sys.argv[1:3]; ex = gd + "/explain-fake.sh"
open(ex, "w").write('#!/bin/sh\necho "$1 $(date +%s%N)"\n'); os.chmod(ex, 0o755)
sp = importlib.util.spec_from_file_location("hd", d + "/hover-daemon.py"); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m)
m.EXPLAIN = ex; dm = object.__new__(m.Daemon); dm.texts, dm.texts_mt = {}, None
a, b = dm.text("ddc-DP-0"), dm.text("ddc-DP-0"); c, e = dm.text("cpu"), dm.text("cpu")
assert a != b and c == e, (a, b, c, e)
PY
# G2d: every creator of $XDG_RUNTIME_DIR/custom_barista leaves it 0700 (also an existing 755 one)
for c in ddc hoverrun hoverpy; do
  xr=$(mktemp -d); mkdir -m 755 "$xr/custom_barista"
  case $c in
    ddc) XDG_RUNTIME_DIR=$xr DDC_SIGNAL=0 "$d/monitor-ddc.sh" DP-0 render >/dev/null 2>&1 ;;
    hoverrun) XDG_RUNTIME_DIR=$xr BARS_ENV=/dev/null HOVER=0 timeout 10 "$d/hover-run.sh" >/dev/null 2>&1 ;;
    hoverpy) XDG_RUNTIME_DIR=$xr python3 -c "import sys; sys.path.insert(0, '$d/hover'); import rundir; rundir.hover_dir()" >/dev/null 2>&1 ;;
  esac
  [ "$(stat -c %a "$xr/custom_barista")" = 700 ] && pass=$((pass+1)) || { echo "FAIL g2d-$c: parent mode $(stat -c %a "$xr/custom_barista")"; fail=$((fail+1)); }
  rm -rf "$xr"
done
# d22: a detect that keeps failing: two quick retries, then every 300 s; a success resets the count
nd; for _ in 1 2 3; do FAKE_DETECT_FAIL=1 DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1; done; n=$(sv detect_fails); DDC_FG=1 dx DP-0 refresh >/dev/null 2>&1
[ "$n,$(sv detect_fails)" = 3,0 ] && pass=$((pass+1)) || { echo "FAIL d22: detect failure count $n,$(sv detect_fails)"; fail=$((fail+1)); }
for r in 2:30:1000000 3:299:999701 3:300:1000000; do IFS=: read -r n age want <<<"$r"
  nd; ms bus= detect_fails=$n try_ts=$((1000000-age)); dx DP-0 bright >/dev/null
  [ "$(sv try_ts)" = "$want" ] && pass=$((pass+1)) || { echo "FAIL d22b: $n failures, ${age}s: try_ts $(sv try_ts)"; fail=$((fail+1)); }
done
# disk2.sh / disk-io.sh (t1-t17): fixtures in testdata/disk2, no real disk
K=$t/disk2; miss() { echo "FAIL $1: $2"; fail=$((fail+1)); }
d2() { DISK2_MOUNTINFO=$K/${1} DISK2_FSTAB=$K/${2} DISK2_DF=$K/${3} DISK2_DF_ROOT=$K/df_root "$d/disk2.sh" "${@:4}"; }
o=$(d2 mi_ok fstab_yes df_ok); check t1 "$o" "1.7TB▁" Idle
jq -e '(.text | contains("#777777")) and (has("icon") | not)' >/dev/null <<<"$o" && pass=$((pass+1)) || miss t1 "not dim, or icon"
o=$(d2 mi_ok fstab_yes df_ok trouble); check t2 "$o" "" Idle
o=$(d2 mi_ok fstab_yes df_180); check t3 "$o" "data2 180GB▇" Warning
o2=$(d2 mi_ok fstab_yes df_180 trouble); check t3b "$o2" "data2 180GB" Warning
[ "$(jq -r .icon <<<"$o"),$(jq -r .icon <<<"$o2")" = null,disk_drive ] && pass=$((pass+1)) || miss t3 icon
check t4 "$(d2 mi_ok fstab_yes df_200)" "data2 200GB▇" Warning
check t5 "$(d2 mi_ok fstab_yes df_45)" "data2  45GB▇" Critical
check t6 "$(d2 mi_none fstab_yes df_ok)" "data2 not mounted" Critical
check t6b "$(d2 mi_none fstab_yes df_ok trouble)" "data2 not mounted" Critical
for f in fstab_none fstab_noauto; do
  o=$(d2 mi_none $f df_ok 2>"$gd/t7"); rc=$?; check t7-$f "$o" "" Idle
  [ $rc = 0 ] && [ ! -s "$gd/t7" ] && pass=$((pass+1)) || miss t7-$f "rc=$rc or stderr"
done
check t8 "$(d2 mi_ro fstab_yes df_ok)" "data2 read-only" Critical
check t8b "$(d2 mi_emerg fstab_yes df_45)" "data2 read-only" Critical
check t9 "$(d2 mi_ok fstab_yes df_bad)" "data2 ERR" Critical
# t18: the bar cell, full eighths rounded down
for r in '12: ' 13:▁ 50:▄ 87:▆ 88:▇ 99:▇ 100:█ '-: '; do
  echo "1671679213568 1967831326720 ${r%%:*}%" >$gd/df18; o=$(DISK2_MOUNTINFO=$K/mi_ok DISK2_DF=$gd/df18 "$d/disk2.sh"); check "t18-${r%%:*}" "$o" "1.7TB${r#*:}" Idle
done
jq -r .text <<<"$o" | grep -qF "<span color='#777777' background='#333333'> </span>" && pass=$((pass+1)) || miss t18 "bar cell colours"
# t19: / has the native bar of used space on DP-0 only
grep -qF "<span color='#777777' background='#333333'>\$used.bar(v:true,max_value:" "$d/../config.toml" && ! grep -q 'used\.bar' "$d/../compact.toml" && pass=$((pass+1)) || miss t19 "native bar"
# io MOUNTINFO SYS NOW STATEDIR [mode]
io() { DISK2_MOUNTINFO=$K/$1 DISKIO_SYS=$K/$2 DISKIO_NOW=$3 DISKIO_STATE=$4 "$d/disk-io.sh" "${@:5}"; }
s=$gd/io11; o=$(io mi_ok sys1 1000 $s); check t10 "$o" "R 0.0kB W 0.0kB" Idle
check t11 "$(io mi_ok sys2 1002 $s)" "R 512MB W 512MB" Idle
[ "$(stat -c %a $s)" = 700 ] && pass=$((pass+1)) || miss t11 "state dir mode"
check t11b "$(io mi_ok sys2 1002.2 $s)" "R 512MB W 512MB" Idle
s=$gd/io12; io mi_swap sys1 1000 $s >/dev/null; check t12 "$(io mi_swap sys2swap 1002 $s)" "R 512MB W 512MB" Idle
s=$gd/io13; io mi_ok sys2 1000 $s >/dev/null; check t13 "$(io mi_ok sys1 1002 $s)" "R 0.0kB W 0.0kB" Idle
s=$gd/io13b; io mi_ok sys1 1000 $s >/dev/null; check t13b "$(io mi_swap sys2 1002 $s)" "R 0.0kB W 0.0kB" Idle
s=$gd/io13c; io mi_ok sys1 1000 $s >/dev/null; check t13c "$(io mi_ok sys2 1031 $s)" "R 0.0kB W 0.0kB" Idle
s=$gd/io14; io mi_none sys1 1000 $s >/dev/null; o=$(io mi_none sys2 1002 $s 2>"$gd/t14"); check t14 "$o" "R 512MB W 0.0kB" Idle
[ ! -s "$gd/t14" ] && pass=$((pass+1)) || miss t14 stderr
check t14b "$(io mi_nodisk sys1 1000 $gd/io14b)" "IO ERR" Critical
# t14c/d: a state that cannot be written, or a writable directory of another user (/var/tmp is root's)
: >$gd/iofile; check t14c "$(io mi_ok sys1 1000 $gd/iofile)" "IO ERR" Critical
check t14d "$(io mi_ok sys1 1000 /var/tmp)" "IO ERR" Critical
o=$(io mi_ok sys1 1000 /var/tmp list); [ "$o" = "IO ERR" ] && pass=$((pass+1)) || miss t14e "$o"
# t14f: a write that fails (file size limit 0, as on a full disk) leaves no temp file
o=$(trap '' XFSZ; ulimit -f 0; io mi_ok sys1 1000 $gd/io14f); check t14f "$o" "IO ERR" Critical
[ -z "$(ls -A $gd/io14f)" ] && pass=$((pass+1)) || miss t14f "left: $(ls -A $gd/io14f)"
# t20: btrfs has an anonymous device number, the counters are those of the mount source
mkdir -p $gd/sysb/class/block/fakebtrfs; echo "0 0 1000 0 0 0 1000" >$gd/sysb/class/block/fakebtrfs/stat
echo "33 2 0:35 /@ / rw - btrfs /dev/fakebtrfs rw" >$gd/mi_btrfs
check t20 "$(DISK2_MOUNTINFO=$gd/mi_btrfs DISKIO_SYS=$gd/sysb DISKIO_NOW=1000 DISKIO_STATE=$gd/io20 "$d/disk-io.sh")" "R 0.0kB W 0.0kB" Idle
t15=; for n in 0 36000 999600 512000000; do
  s=$gd/io15-$n; mkdir -p $s; printf '1000\n/ 253:0 1000 1000 0 0\n' >$s/disk-io
  mkdir -p $gd/sys15-$n/dev/block/253:0; echo "0 0 $((1000 + n*2/512)) 0 0 0 1000" >$gd/sys15-$n/dev/block/253:0/stat
  o=$(DISK2_MOUNTINFO=$K/mi_none DISKIO_SYS=$gd/sys15-$n DISKIO_NOW=1002 DISKIO_STATE=$s "$d/disk-io.sh" | jq -r .text | strip); t15+="${#o} "
done; [ "$t15" = "15 15 15 15 " ] && pass=$((pass+1)) || miss t15 "widths $t15"
# t21: both mounts on one device count once
sed 's/253:1/253:0/' $K/mi_ok >$gd/mi_same; mkdir -p $gd/io21; printf '1000\n/ 253:0 1000 1000 0 0\n/data2 253:0 1000 1000 0 0\n' >$gd/io21/disk-io
check t21 "$(DISK2_MOUNTINFO=$gd/mi_same DISKIO_SYS=$gd/sys15-512000000 DISKIO_NOW=1002 DISKIO_STATE=$gd/io21 "$d/disk-io.sh")" "R 512MB W 0.0kB" Idle
# t22: a df that ignores TERM and leaves a child holding its output (as one stuck in the kernel): ERR after 2 s
# (own mount path: the live bar's df does not count)
mkdir -p $gd/stuck; printf '#!/bin/sh\ntrap "" TERM\necho run >>"$0.log"\nsetsid sleep 8\n' >$gd/stuck/df; chmod +x $gd/stuck/df
sed "s| /data2 | $gd/data2 |" $K/mi_ok >$gd/mi_stuck
st() { PATH=$gd/stuck:$PATH DISK2_STUCK=1 DISK2_PATH=$gd/data2 DISK2_MOUNTINFO=$gd/mi_stuck "$d/disk2.sh" "$@"; }
t0=$(date +%s%N); o=$(st); ms=$((($(date +%s%N)-t0)/1000000)); check t22 "$o" "data2 ERR" Critical
(( ms > 1800 && ms < 6000 )) && pass=$((pass+1)) || miss t22 "${ms}ms"
# t22c: the tooltip with stdout and stderr captured, as the hover daemon does: nothing may hold them until df ends
t0=$(date +%s%N); o=$(PATH=$gd/stuck:$PATH DISK2_PATH=$gd/data2 DISK2_MOUNTINFO=$gd/mi_stuck DISK2_FSTAB=$K/fstab_yes "$d/explain.sh" disk 2>&1); ms=$((($(date +%s%N)-t0)/1000000))
(( ms < 5000 )) && grep -qx "$gd/data2  no answer from df" <<<"$o" && pass=$((pass+1)) || miss t22c "${ms}ms $o"
# t22b: no df while an old one is left (started here and not ended by timeout, so load cannot end it early);
# t22d: a program that only ends in the same words does not count
dfa="-B1 --output=avail,size,pcent $gd/data2"
: >$gd/stuck/df.log; $gd/stuck/df $dfa >/dev/null 2>&1 & stuck=$!; sleep 2.5
check t22b "$(st)" "data2 ERR" Critical
[ "$(wc -l <$gd/stuck/df.log)" = 1 ] && pass=$((pass+1)) || miss t22b "a second df started"
kill -9 $stuck; wait $stuck 2>/dev/null
sh -c 'sleep 8; :' watch df $dfa >/dev/null 2>&1 & other=$!; sleep 2.5
mkdir -p $gd/quick; printf '#!/bin/sh\necho "1671679213568 1967831326720 16%%"\n' >$gd/quick/df; chmod +x $gd/quick/df
o=$(PATH=$gd/quick:$PATH DISK2_STUCK=1 DISK2_PATH=$gd/data2 DISK2_MOUNTINFO=$gd/mi_stuck "$d/disk2.sh" trouble); [ "$(jq -r .state <<<"$o")" = Idle ] && pass=$((pass+1)) || miss t22d "$o"
kill $other; wait $other 2>/dev/null
# t16: hover texts
xp() { DISK2_MOUNTINFO=$K/$1 DISK2_FSTAB=$K/$2 DISK2_DF=$K/df_ok DISK2_DF_ROOT=$K/df_root DISKIO_SYS=$K/sys1 DISKIO_STATE=$gd/io16 "$d/explain.sh" $3; }
o=$(xp mi_ok fstab_yes disk); [ "$o" = $'Number: free GB (10^9 bytes); small bar: used space\n/  659GB free of 2.0TB, 65% used\n/data2  1.7TB free of 2.0TB, 16% used\n/ yellow at 100 GB, red at 30 GB\n/data2 yellow at 200 GB, red at 50 GB' ] && pass=$((pass+1)) || miss t16-disk "$o"
o=$(xp mi_none fstab_yes disk); [ "$(wc -l <<<"$o")" = 6 ] && grep -qx '/data2  not mounted' <<<"$o" && grep -qx 'Check: systemctl status data2.mount' <<<"$o" && pass=$((pass+1)) || miss t16-off "$o"
o=$(xp mi_ro fstab_yes disk); grep -q '16% used, read-only$' <<<"$o" && grep -qx 'Check: journalctl -k -g ext4' <<<"$o" && pass=$((pass+1)) || miss t16-ro "$o"
o=$(xp mi_none fstab_none disk); [ "$(wc -l <<<"$o")" = 3 ] && ! grep -q data2 <<<"$o" && pass=$((pass+1)) || miss t16-d0 "$o"
# t16-hang: df that never answers, list still ends before the hover daemon's 2 s
mkdir -p $gd/hang; printf '#!/bin/sh\nexec sleep 10\n' >$gd/hang/df; chmod +x $gd/hang/df
t0=$(date +%s%N); o=$(PATH=$gd/hang:$PATH DISK2_MOUNTINFO=$K/mi_ok DISK2_FSTAB=$K/fstab_yes "$d/disk2.sh" list); ms=$((($(date +%s%N)-t0)/1000000))
(( ms < 2000 )) && grep -qx '/data2  no answer from df' <<<"$o" && pass=$((pass+1)) || miss t16-hang "${ms}ms $o"
o=$(xp mi_ok fstab_yes io); [ "$o" = $'Disk read (R) and write (W) per second, both disks added up\n/  R 0.0kB  W 0.0kB\n/data2  R 0.0kB  W 0.0kB' ] && pass=$((pass+1)) || miss t16-io "$o"
o=$(xp mi_none fstab_none io); [ "$o" = $'Disk read (R) and write (W) per second\n/  R 0.0kB  W 0.0kB' ] && pass=$((pass+1)) || miss t16-io0 "$o"
o=$(DISK2_MOUNTINFO=$K/mi_ok DISKIO_SYS=$K/sys1 DISKIO_STATE=/var/tmp "$d/explain.sh" io); [ "$o" = $'Disk read (R) and write (W) per second\nIO ERR' ] && pass=$((pass+1)) || miss t16-ioerr "$o"
o=$("$d/gen-compact.sh" -); grep -q 'disk2\.sh trouble"' <<<"$o" && ! grep -q 'disk-io\.sh' <<<"$o" && pass=$((pass+1)) || miss t17 "compact disk blocks"
# CHIP-VOL (c1-c27): fake amixer in testdata/chip; CHIP_AMIXER, CHIP_CARD_DIR and CHIP_SIGNAL=0 always set (never the real mixer)
cv=$gd/cv; mkdir -p $cv/card
chip() { CHIP_AMIXER=${CHIP_AMIXER:-$t/chip/amixer} CHIP_CARD_DIR=${CHIP_CARD_DIR:-$cv/card} CHIP_STATE_DIR=$cv/state CHIP_SIGNAL=0 CHIP_FAKE=$cv "$d/chip-vol.sh" "$@"; }
cv_set() { echo "$1" >$cv/level; echo "${2:-on}" >$cv/switch; rm -rf $cv/state; : >$cv/log; }
cv_is() { [ "$(cat $cv/level) $(cat $cv/switch)" = "$2" ] && pass=$((pass+1)) || miss "$1" "$(cat $cv/level) $(cat $cv/switch), want $2"; }
amp=$'\U000F0030'; lens=
cv_row() { local o; o=$(chip); check $1 "$o" "$amp $2" $3; lens+="$(len "$o") "; }   # c6 collects the widths
cv_set 75; cv_row c1 " 86" Info
for r in "74: 85" "76: 87" "7:  8" "0:  0" 87:100; do cv_set ${r%%:*}; cv_row c2 "${r#*:}" Warning; done
cv_set 75 off; cv_row c3 MUT Warning
for m in fail rubbish sleep; do cv_set 75; t0=$(date +%s); CHIP_MODE=$m cv_row c4-$m ERR Critical
  [ $(($(date +%s)-t0)) -le 3 ] && pass=$((pass+1)) || miss c4-$m slow; done
CHIP_AMIXER=/nonexistent cv_row c4-missing ERR Critical
CHIP_AMIXER=/nonexistent chip >/dev/null && pass=$((pass+1)) || miss c4 "exit code"
cv_set 75; [ "$(CHIP_CARD_DIR=$cv/nocard chip)" = '{"text":""}' ] && [ ! -s $cv/log ] && pass=$((pass+1)) || miss c5-card "$(cat $cv/log)"
[ "$(CHIP_MODE=noctl chip)" = '{"text":""}' ] && pass=$((pass+1)) || miss c5-ctl "$(CHIP_MODE=noctl chip)"
[ "$(CHIP_RANGE=64 chip)" = '{"text":""}' ] && pass=$((pass+1)) || miss c5-range "$(CHIP_RANGE=64 chip)"
[ "$(tr ' ' '\n' <<<"$lens" | grep . | sort -u | wc -l)" = 1 ] && pass=$((pass+1)) || miss c6 "widths $lens"
for r in 75:71 77:75 2:0 0:0; do cv_set ${r%:*}; chip down; cv_is c7 "${r#*:} on"; done
! grep -q cset $cv/log && pass=$((pass+1)) || miss c7 "cset at 0"
for r in 71:75 73:75 7:11; do cv_set ${r%:*}; chip up; cv_is c8 "${r#*:} on"; done
ups() { local i; for i in $(seq 0 $(($1-1))); do CHIP_NOW_MS=$((1000000+i*$2)) chip up; done; }
cv_set 63; ups 10 50; cv_is c9 "75 on"
cv_set 75; mkdir -p $cv/state; echo 1 >$cv/state/chip-vol.lock; ups 10 50; cv_is c10 "79 on"
cv_set 75; for i in 0 1 2 3 4; do CHIP_NOW_MS=$((1000000+i*1000)) chip up; cat $cv/level; done >$cv/seq
[ "$(tr '\n' ' ' <$cv/seq)" = "79 83 87 87 87 " ] && pass=$((pass+1)) || miss c11 "$(tr '\n' ' ' <$cv/seq)"
cv_set 75; for i in 1 2 3 4 5; do chip down & done; wait; cv_is c12 "55 on"
cv_set 7 off; chip normal; cv_is c13 "23 on"
grep cset $cv/log | head -1 | grep -q Volume && grep cset $cv/log | tail -1 | grep -q Switch && pass=$((pass+1)) || miss c13 "order $(cat $cv/log)"
cv_set 7 off; CHIP_MODE=nowrite chip normal; ! grep -q 'Playback Switch' $cv/log && pass=$((pass+1)) || miss c13 "switched on after a failed level write"
cv_set 75; for a in up down normal; do
  for m in fail rubbish sleep noctl; do CHIP_MODE=$m chip $a; done
  CHIP_AMIXER=/nonexistent chip $a; CHIP_CARD_DIR=$cv/nocard chip $a; CHIP_RANGE=64 chip $a; done
! grep -q cset $cv/log && pass=$((pass+1)) || miss c14 "$(grep cset $cv/log | head -3)"
for r in 7:23 58:74 70:75 87:75; do cv_set ${r%:*}; chip normal; cv_is c18 "${r#*:} on"; done
cks() { local i; for i in $(seq 0 $(($1-1))); do CHIP_NOW_MS=$((1000000+i*$2)) chip normal; done; }
cv_set 7; cks 5 200; cv_is c19 "23 on"
cv_set 7; cks 5 1000; cv_is c19 "75 on"
cv_set 75; ups 30 50; cv_is c20 "79 on"
cv_set 75; ups 2 999; cv_is c21 "79 on"
# time that can't be read back (lock file write-only) or stored (/dev/null): no notch above normal, no raising click
for s in 200 null; do cv_set 75; mkdir -p $cv/state
  if [ $s = null ]; then ln -s /dev/null $cv/state/chip-vol.lock; else : >$cv/state/chip-vol.lock; chmod 200 $cv/state/chip-vol.lock; fi
  for i in 1 2 3; do CHIP_NOW_MS=$((1000000+i*2000)) chip up; done 2>/dev/null; cv_is c22-$s "75 on"
  echo 7 >$cv/level; chip normal 2>/dev/null; cv_is c22-$s "7 on"; done
# c23: the notch counts from its arrival, a slow read does not age it
cv_set 75; mkdir -p $cv/state; echo $((${EPOCHREALTIME/[.,]/} / 1000 - 600)) >$cv/state/chip-vol.lock; CHIP_DELAY=0.6 chip up; cv_is c23 "75 on"
# c25: stored time ahead of the notch: 0.5 s = too close, far = clock set back, counts
for r in 500:75 9000000:79; do cv_set 75; mkdir -p $cv/state; echo $((1000000+${r%:*})) >$cv/state/chip-vol.lock; ups 1 0; cv_is c25-${r%:*} "${r#*:} on"; done
# c26: a late event (third) does not make the next raise count too early
at() { local a=$1 i; shift; for i; do CHIP_NOW_MS=$i chip $a; done; }
cv_set 75; at up 1000 2000 1100 2150; cv_is c26-up "83 on"
cv_set 7; at normal 1000 2000 1100 2150; cv_is c26-click "39 on"
# c27: clock set back by 0.9 s: held back, open again 1 s after the stored time
cv_set 75; at up 10000 9100 9500; cv_is c27 "79 on"; at up 11000; cv_is c27 "83 on"
cv_set 75; o=$(CHIP_MODE=fail chip info); [ "$(wc -l <<<"$o")" = 3 ] && ! grep -qE 'Scroll|click' <<<"$o" && pass=$((pass+1)) || miss c24 "$o"
t0=$(date +%s%N); o=$(CHIP_MODE=sleep chip info); ms=$((($(date +%s%N)-t0)/1000000))
(( ms < 1800 )) && grep -q 'amixer failed' <<<"$o" && pass=$((pass+1)) || miss c24 "hang ${ms}ms $o"
cv_set 75 off; chip down; cv_is c15 "71 off"; check c15 "$(chip)" "$amp MUT" Warning
for f in config.toml compact.toml; do
  [ "$(grep -c '^command = .*chip-vol\.sh"$' "$d/../$f")" = 1 ] && [ "$(grep -c '^signal = 8$' "$d/../$f")" = 1 ] &&
    awk '/^\[\[block\]\]$/ { prev = cur; cur = "" } /^block = |^command = / { cur = cur $0 } /chip-vol\.sh"$/ && /^command/ { s = prev ~ /"sound"/; in_c = 1; next } /^\[\[block\]\]$/ { in_c = 0 } in_c && /^hide_when_empty/ { h = 1 } END { exit !(s && !h) }' "$d/../$f" &&
    pass=$((pass+1)) || miss c16 "$f"
done
cv_set 75; o=$(CHIP_AMIXER=$t/chip/amixer CHIP_CARD_DIR=$cv/card CHIP_FAKE=$cv "$d/explain.sh" chipvol)
[ "$(wc -l <<<"$o")" = 6 ] && grep -q 'Now 86 of 100 (-9 dB), on. Normal: 86, grey' <<<"$o" && grep -q '^Left click: to 86 (19 up at most, once a second), unmute\.$' <<<"$o" && grep -q '^If the level is low, turn the normal volume down before raising it\.$' <<<"$o" && pass=$((pass+1)) || miss c17 "$o"
[ "$(DISPLAY="" python3 "$d/hover-daemon.py" --selftest 2>&1 | grep -c '[0-9]:chipvol')" = 2 ] && grep -q 'key in (.*"chipvol")' "$d/hover-daemon.py" && pass=$((pass+1)) || miss c17 "key lookup / re-read"
echo "pass=$pass fail=$fail"; [ $fail -eq 0 ]
