#!/usr/bin/env bash
# Second disk (/data2): free space, or trouble. Usage: disk2.sh [trouble|list]; "trouble" (compact bar) hides the normal
# state and adds an icon, "list" prints the hover text. Spec: docs/design/DISK2-second-ssd/spec.md
WARN_GB=200; CRIT_GB=50
export LC_ALL=C
p=${DISK2_PATH:-/data2}; mi=${DISK2_MOUNTINFO:-/proc/self/mountinfo}; fstab=${DISK2_FSTAB:-/etc/fstab}; n=${p##*/}
eng3() { awk -v v="$1" 'BEGIN { i = 3; while (v/1000^i >= 999.5 && i < 4) i++; x = v/1000^i; printf (x < 9.95 ? "%.1f" : "%3.0f") "%sB", x, substr("kMGT", i, 1) }'; }
# used space as one bar cell, same rule as the native bar of the / block: full eighths, rounded down (an array: LC_ALL=C would cut a string by bytes)
bar() {
  local g=(' ' ▁ ▂ ▃ ▄ ▅ ▆ ▇ █) u=${pct%\%}; [[ $u =~ ^[0-9]+$ ]] || u=0
  printf "<span color='#777777' background='#333333'>%s</span>" "${g[u*8/100]}"
}
# the normal-day text (state D6): an option switch (spec, "Switching") changes this function
normal() { printf "<span color='#777777'>%s</span>%s" "$(eng3 "$free")" "$(bar)"; }
# space PATH FILE: sets free, size, pct from df (or from FILE, for tests); false without a number
# df limit per disk: list mode asks both disks and the hover daemon gives up after 2 s
dfwait=2; [ "${1:-}" = list ] && dfwait=0.8
# df runs beside the shell, so read gives up in time even when df does not die; while one older than 5 s is left
# (stuck in the kernel), no further df is started. exec: no process may keep the caller's stderr, the hover daemon waits for it
space() {
  local line=
  if [ -n "$2" ]; then line=$(tail -n1 "$2" 2>/dev/null)
  elif ! pgrep -O "${DISK2_STUCK:-5}" -f "^([^ ]*/)?((ba)?sh [^ ]*/)?df -B1 --output=avail,size,pcent $1\$" >/dev/null 2>&1; then
    read -r -t $dfwait line < <(exec 2>/dev/null; timeout -k 1 $dfwait df -B1 --output=avail,size,pcent "$1" | tail -n1)
  fi
  read -r free size pct <<<"$line"
  [[ $free =~ ^[0-9]+$ && $size =~ ^[0-9]+$ ]]
}

# last mountinfo line for the path: per-mount options (field 6), super options (last field)
read -r opts super < <(awk -v p="$p" '$5 == p { o = $6; s = $NF } END { if (o != "") print o, s }' "$mi" 2>/dev/null)
mounted=${opts:+1}; ro=
[[ ,$opts, == *,ro,* || ,$super, == *,@(ro|emergency_ro|shutdown),* ]] && ro=1
want=
if [ -z "$mounted" ]; then
  o=$(awk -v p="$p" '$1 !~ /^#/ && $2 == p { o = $4 } END { print o }' "$fstab" 2>/dev/null)
  [[ -n $o && ,$o, != *,noauto,* ]] && want=1
fi

if [ "${1:-}" = list ]; then
  echo "Number: free GB (10^9 bytes); small bar: used space"
  if space / "${DISK2_DF_ROOT:-}"; then echo "/  $(eng3 "$free") free of $(eng3 "$size"), $pct used"; else echo "/  no answer from df"; fi
  hint=
  if [ -n "$mounted" ]; then
    if space "$p" "${DISK2_DF:-}"; then l="$p  $(eng3 "$free") free of $(eng3 "$size"), $pct used"; else l="$p  no answer from df"; fi
    [ -n "$ro" ] && { l+=", read-only"; hint="Check: journalctl -k -g ext4"; }
    echo "$l"
  elif [ -n "$want" ]; then echo "$p  not mounted"; hint="Check: systemctl status $n.mount"; fi
  echo "/ yellow at 100 GB, red at 30 GB"
  [ -n "$mounted$want" ] && echo "$p yellow at $WARN_GB GB, red at $CRIT_GB GB"
  [ -n "$hint" ] && echo "$hint"
  exit 0
fi

state=Critical
if [ -z "$mounted" ]; then
  if [ -n "$want" ]; then text="$n not mounted"; else text=; state=Idle; fi
elif [ -n "$ro" ]; then text="$n read-only"
elif ! space "$p" "${DISK2_DF:-}"; then text="$n ERR"
elif (( free <= CRIT_GB * 1000000000 )); then text="$n $(eng3 "$free")"; [ "${1:-}" = trouble ] || text+=$(bar)
elif (( free <= WARN_GB * 1000000000 )); then text="$n $(eng3 "$free")"; state=Warning; [ "${1:-}" = trouble ] || text+=$(bar)
else
  state=Idle
  if [ "${1:-}" = trouble ]; then text=; else text=$(normal); fi
fi
icon=; [ "${1:-}" = trouble ] && [ -n "$text" ] && icon=disk_drive
jq -nc --arg t "$text" --arg s "$state" --arg i "$icon" '{state: $s, text: $t} + (if $i == "" then {} else {icon: $i} end)'
