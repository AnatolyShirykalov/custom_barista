#!/usr/bin/env bash
# Disk read/write per second, / and /data2 added up. Disks are found by mount point at every run (dm numbers can swap).
# Usage: disk-io.sh [list]; "list" prints one hover line per mounted disk from the stored rates, without writing.
# Spec: docs/design/DISK2-second-ssd/spec.md
export LC_ALL=C
sys=${DISKIO_SYS:-/sys}; mi=${DISK2_MOUNTINFO:-/proc/self/mountinfo}
dir=${DISKIO_STATE:-${XDG_RUNTIME_DIR:-/tmp}/custom_barista}; state=$dir/disk-io
now=${DISKIO_NOW:-${EPOCHREALTIME/,/.}}

# counters PATH: "id sectors_read sectors_written" of the disk mounted there; false without counters
counters() {
  local dev src id f s
  read -r dev src < <(awk -v p="$1" '$5 == p { d = $3; for (i = 7; i < NF; i++) if ($i == "-") s = $(i+2) } END { if (d != "") print d, s }' "$mi" 2>/dev/null)
  [ -n "$dev" ] || return 1
  if [[ $dev == 0:* ]]; then # btrfs: anonymous device number, go by the mount source
    [[ $src == /dev/* ]] || return 1
    id=$(basename "$(readlink -f "$src")"); f=$sys/class/block/$id/stat
  else id=$dev; f=$sys/dev/block/$dev/stat; fi
  read -ra s 2>/dev/null <"$f" || return 1
  [[ ${s[2]} =~ ^[0-9]+$ && ${s[6]} =~ ^[0-9]+$ ]] || return 1
  echo "$id ${s[2]} ${s[6]}"
}
# "path id read written" per mounted disk, the same device only once
cur= seen=
for p in / "${DISK2_PATH:-/data2}"; do
  c=$(counters "$p") || continue
  [ "${c%% *}" = "$seen" ] && continue
  seen=${c%% *}; cur+="$p $c"$'\n'
done

# a state directory of another user (the /tmp fallback is shared) is neither read nor written
[ -e "$dir" ] && [ ! -O "$dir" ] && state=/dev/null/disk-io

# state file: line 1 the time, then "path id read written read_rate write_rate"
old=$(cat "$state" 2>/dev/null)
# under 0.5 s since the last run: the stored rates are shown and the state stays
read -r keep < <(awk -v now="$now" 'NR == 1 { d = now - $1; print (d >= 0 && d < 0.5) }' <<<"$old")
rows=$(awk -v now="$now" -v keep="${keep:-0}" -v list="${1:-}" '
  FNR == NR { if (FNR == 1) t = $1; else { id[$1] = $2; r[$1] = $3; w[$1] = $4; rr[$1] = $5; wr[$1] = $6 } next }
  NF {
    a = b = 0; dt = now - t; same = id[$1] == $2
    if (list == "list" || keep) { if (same) { a = rr[$1]; b = wr[$1] } }
    else if (same && dt > 0 && dt <= 30 && $3 >= r[$1] && $4 >= w[$1]) { a = ($3 - r[$1]) * 512 / dt; b = ($4 - w[$1]) * 512 / dt }
    printf "%s %s %s %s %.0f %.0f\n", $1, $2, $3, $4, a, b }' <(printf '%s\n' "$old") <(printf '%s' "$cur"))

# eng3 of the spec, smallest unit k (5 characters)
awk_eng='function eng3(v,  i, x) { i = 1; while (v/1000^i >= 999.5 && i < 4) i++; x = v/1000^i; return sprintf(x < 9.95 ? "%.1f" : "%3.0f", x) substr("kMGT", i, 1) "B" }'
if [ "${1:-}" = list ]; then
  # the same error as the block; list writes nothing, so a failed write is not seen here
  if [[ $state == /dev/null/* || $rows != "/ "* ]]; then echo "IO ERR"; exit 0; fi
  awk "$awk_eng"' NF { printf "%s  R %s  W %s\n", $1, eng3($5), eng3($6) }' <<<"$rows"
  exit 0
fi
werr=
if [ "${keep:-0}" != 1 ]; then
  mkdir -p -m 700 "$dir" 2>/dev/null; chmod 700 "$dir" 2>/dev/null
  { printf '%s\n%s\n' "$now" "$rows" >"$state.$$" && mv -f "$state.$$" "$state"; } 2>/dev/null || { werr=1; rm -f "$state.$$" 2>/dev/null; }
fi
# without a stored state every rate would read 0.0kB, as if idle
if [[ $rows != "/ "* || -n $werr ]]; then
  jq -nc '{icon: "disk_drive", state: "Critical", text: "IO ERR"}'
else
  text=$(awk "$awk_eng"' { a += $5; b += $6 } END { dim = "<span color=\047#777777\047>"; printf "%sR</span> %s %sW</span> %s", dim, eng3(a), dim, eng3(b) }' <<<"$rows")
  jq -nc --arg t "$text" '{icon: "disk_drive", state: "Idle", text: $t}'
fi
