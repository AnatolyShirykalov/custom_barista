#!/usr/bin/env bash
# Sound chip level block: ALC1220 "Master" as 0-100 (dB in the hover text), the second number after the volume.
# Usage: chip-vol.sh [up|down|normal|info]   block json / scroll step (4 raw) / toward 86 (16 raw up at most), unmuted / hover text
# No state for the level, no worker, never a process that stays (an open card blocks the codec setup).
# Spec: docs/design/CHIP-VOL/spec.md. Test overrides: CHIP_AMIXER, CHIP_CARD_DIR, CHIP_STATE_DIR, CHIP_NOW_MS,
# CHIP_SIGNAL=0 (no pkill), CHIP_CONFIG (config.toml for the dim colour).
set -u
op=${1:-}
self=$(readlink -f "$0")
amixer=${CHIP_AMIXER:-amixer}; card=${CHIP_CARD_DIR:-/proc/asound/Generic_1}
NORMAL=75 MAX=87 STEP=4 CLICK=16

# sets ST (ok|none|err) and for ok: V (raw level), SW (on|off)
read_chip() {
  local out rc
  ST=none; [ -d "$card" ] || return 0
  out=$(LC_ALL=C timeout "${1:-2}" "$amixer" -c Generic_1 sget Master 2>&1); rc=$?
  [[ $out == *"Unable to find simple control"* ]] && return 0
  ST=err; [ $rc = 0 ] && [[ $out =~ Limits:\ Playback\ ([0-9]+)\ -\ ([0-9]+) ]] || return 0
  [ "${BASH_REMATCH[1]} ${BASH_REMATCH[2]}" = "0 $MAX" ] || { ST=none; return 0; }   # another codec
  local re='Playback ([0-9]+) \[[0-9]+%\] \[[^]]*dB\] \[(on|off)\]'
  [[ $out =~ $re ]] && [ "${BASH_REMATCH[1]}" -le $MAX ] || return 0
  V=${BASH_REMATCH[1]} SW=${BASH_REMATCH[2]} ST=ok
}
db() { local n=$(( (6525 - 75 * $1 + 50) / 100 )); [ $n = 0 ] && echo 0 || echo "-$n"; }   # 0.75 dB per step
pct() { echo $(( ($1 * 200 + MAX) / (2 * MAX) )); }                                     # the bar's number, 0-100
cset() { timeout 2 "$amixer" -q -c Generic_1 cset name="Master Playback $1" "$2" >/dev/null 2>&1; }
signal() { [ "${CHIP_SIGNAL:-1}" = 0 ] || pkill -u "$UID" -RTMIN+8 -x i3status-rs 2>/dev/null; return 0; }

render() {
  local n st dim cfg=${CHIP_CONFIG:-${self%/*}/../config.toml}
  read_chip
  case $ST in
    none) echo '{"text":""}'; return ;;
    err) n=ERR st=Critical ;;
    ok) if [ "$SW" = off ]; then n=MUT st=Warning
        else n=$(pct "$V"); st=Warning; [ "$V" = $NORMAL ] && st=Info; fi ;;
  esac
  dim=$(sed -n 's/^info_fg *= *"\(#[0-9a-fA-F]*\)".*/\1/p' "$cfg" 2>/dev/null | head -1)
  printf '{"text":"<span foreground='"'%s'"'>%s</span> %3s","state":"%s"}\n' "${dim:-#777777}" $'\U000F0030' "$n" "$st"
}

info() {
  read_chip 1   # the hover daemon gives up after 2 s
  [ $ST = none ] && { echo 'No ALC1220 sound chip on this machine.'; return; }
  echo "Sound chip's own level (ALC1220 Master), after the normal volume. 100 = full."
  if [ $ST = err ]; then printf '%s\n' 'amixer failed: level unknown.' 'Not for USB or HDMI sound.'; return
  else
    local now; now="Now $(pct "$V") of 100 ($(db "$V") dB), on."
    [ "$SW" = off ] && now="Now muted (level $(pct "$V") of 100, $(db "$V") dB)."
    echo "$now Normal: $(pct $NORMAL), grey; anything else is yellow."
  fi
  echo 'Not for USB or HDMI sound.'
  echo 'Scroll: about 5 per notch; a fast scroll up stops near normal.'
  echo "Left click: to $(pct $NORMAL) (19 up at most, once a second), unmute."
  echo 'If the level is low, turn the normal volume down before raising it.'
}

# loudness guard: stores this raise's time; true only if it was stored and the raise before is 1 s or more away
# (either way: parallel ones can come out of order; a time 1 s or more ahead = clock set back, counts as long ago).
# A late one leaves the newer time in place; that time is under 1 s ahead, so the guard opens again within 2 s.
spaced() {
  local last= back= d=1000
  read -r last <"$lock"
  [[ $last =~ ^[1-9][0-9]*$ ]] && d=$((now - last))
  [ $d -lt 0 ] && [ $d -gt -1000 ] && return 1
  echo "$now" >"$lock"; read -r back <"$lock"
  [ "$back" = "$now" ] && [ ${d#-} -ge 1000 ]
} 2>/dev/null

# runs under the lock (fd 9 = the lock file, which holds the time in ms of the last up notch or raising click)
act() {
  local n
  read_chip; [ $ST = ok ] || return 0
  case $op in
    normal)
      n=$NORMAL
      if [ "$V" -lt $NORMAL ]; then
        spaced || return 0
        [ $((V + CLICK)) -lt $NORMAL ] && n=$((V + CLICK))
      fi
      cset Volume $n && cset Switch on && signal
      return ;;
    down) n=$((V - STEP)); [ "$V" -gt $NORMAL ] && [ $n -lt $NORMAL ] && n=$NORMAL; [ $n -lt 0 ] && n=0 ;;
    up)
      n=$((V + STEP))
      if [ "$V" -lt $NORMAL ]; then spaced; [ $n -gt $NORMAL ] && n=$NORMAL   # below normal: time stored, never held back
      else spaced || n=$V; fi
      [ $n -gt $MAX ] && n=$MAX ;;
  esac
  [ $n = "$V" ] || { cset Volume $n && signal; }
}

case $op in
  '') render ;;
  info) info ;;
  up|down|normal)
    now=${CHIP_NOW_MS:-$((${EPOCHREALTIME/[.,]/} / 1000))}   # when the notch arrived, not after the lock and the read
    dir=${CHIP_STATE_DIR:-}
    if [ -z "$dir" ]; then
      if [ -n "${XDG_RUNTIME_DIR:-}" ]; then dir=$XDG_RUNTIME_DIR/custom_barista
      else dir=/tmp/custom_barista-$UID; fi
    fi
    umask 077; mkdir -p "$dir" 2>/dev/null
    [ -O "$dir" ] || exit 0
    lock=$dir/chip-vol.lock
    ( flock -w 1 9 || exit 0; act ) 9>>"$lock" ;;
esac
exit 0
