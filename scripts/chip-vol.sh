#!/usr/bin/env bash
# Sound chip level block: ALC1220 "Master" as dB below full, the second number after the volume.
# Usage: chip-vol.sh [up|down|normal|info]   block json / scroll step (3 dB) / back to -9 dB, unmuted / hover text
# No state for the level, no worker, never a process that stays (an open card blocks the codec setup).
# Spec: docs/design/CHIP-VOL/spec.md. Test overrides: CHIP_AMIXER, CHIP_CARD_DIR, CHIP_STATE_DIR, CHIP_NOW_MS,
# CHIP_SIGNAL=0 (no pkill), CHIP_CONFIG (config.toml for the dim colour).
set -u
op=${1:-}
self=$(readlink -f "$0")
amixer=${CHIP_AMIXER:-amixer}; card=${CHIP_CARD_DIR:-/proc/asound/Generic_1}
NORMAL=75 MAX=87 STEP=4

# sets ST (ok|none|err) and for ok: V (raw level), SW (on|off)
read_chip() {
  local out rc
  ST=none; [ -d "$card" ] || return 0
  out=$(LC_ALL=C timeout 2 "$amixer" -c Generic_1 sget Master 2>&1); rc=$?
  [[ $out == *"Unable to find simple control"* ]] && return 0
  ST=err; [ $rc = 0 ] && [[ $out =~ Limits:\ Playback\ ([0-9]+)\ -\ ([0-9]+) ]] || return 0
  [ "${BASH_REMATCH[1]} ${BASH_REMATCH[2]}" = "0 $MAX" ] || { ST=none; return 0; }   # another codec
  local re='Playback ([0-9]+) \[[0-9]+%\] \[[^]]*dB\] \[(on|off)\]'
  [[ $out =~ $re ]] && [ "${BASH_REMATCH[1]}" -le $MAX ] || return 0
  V=${BASH_REMATCH[1]} SW=${BASH_REMATCH[2]} ST=ok
}
db() { local n=$(( (6525 - 75 * $1 + 50) / 100 )); [ $n = 0 ] && echo 0 || echo "-$n"; }   # 0.75 dB per step
cset() { timeout 2 "$amixer" -q -c Generic_1 cset name="Master Playback $1" "$2" >/dev/null 2>&1; }
signal() { [ "${CHIP_SIGNAL:-1}" = 0 ] || pkill -u "$UID" -RTMIN+8 -x i3status-rs 2>/dev/null; return 0; }

render() {
  local n st dim cfg=${CHIP_CONFIG:-${self%/*}/../config.toml}
  read_chip
  case $ST in
    none) echo '{"text":""}'; return ;;
    err) n=ERR st=Critical ;;
    ok) if [ "$SW" = off ]; then n=MUT st=Warning
        else n=$(db "$V"); st=Warning; [ "$V" = $NORMAL ] && st=Info; fi ;;
  esac
  dim=$(sed -n 's/^info_fg *= *"\(#[0-9a-fA-F]*\)".*/\1/p' "$cfg" 2>/dev/null | head -1)
  printf '{"text":"<span foreground='"'%s'"'>%s</span> %3s","state":"%s"}\n' "${dim:-#777777}" $'\U000F0030' "$n" "$st"
}

info() {
  read_chip
  [ $ST = none ] && { echo 'No ALC1220 sound chip on this machine.'; return; }
  echo 'Sound chip level (ALC1220 Master), dB below full. Not the normal volume.'
  if [ $ST = err ]; then echo 'amixer failed: level unknown.'
  else
    local now="Now $(db "$V") dB ($V of $MAX), on."
    [ "$SW" = off ] && now="Now muted (level $(db "$V") dB, $V of $MAX)."
    echo "$now Normal: $(db $NORMAL) dB, grey; anything else is yellow."
  fi
  echo 'Not for USB or HDMI sound.'
  echo 'Scroll: 3 dB per notch; a fast scroll up stops near normal.'
  echo "Left click: back to $(db $NORMAL) dB and unmuted. Quiet before? Lower the normal volume first."
}

# runs under the lock (fd 9 = the lock file, which holds the time of the last up notch in ms)
act() {
  local n now last=
  read_chip; [ $ST = ok ] || return 0
  if [ "$op" = normal ]; then
    cset Volume $NORMAL && cset Switch on && signal
    return
  fi
  if [ "$op" = down ]; then
    n=$((V - STEP)); [ "$V" -gt $NORMAL ] && [ $n -lt $NORMAL ] && n=$NORMAL; [ $n -lt 0 ] && n=0
  else
    now=${CHIP_NOW_MS:-$((${EPOCHREALTIME/[.,]/} / 1000))}
    read -r last <"$lock"; echo "$now" >"$lock"
    n=$((V + STEP))
    if [ "$V" -lt $NORMAL ]; then [ $n -gt $NORMAL ] && n=$NORMAL
    # loudness guard: at normal or above a notch counts only 1 s after the previous one (a later "last" = clock set back)
    elif [[ $last =~ ^[0-9]+$ ]] && [ "$last" -le "$now" ] && [ $((now - last)) -lt 1000 ]; then n=$V
    fi
    [ $n -gt $MAX ] && n=$MAX
  fi
  [ $n = "$V" ] || { cset Volume $n && signal; }
}

case $op in
  '') render ;;
  info) info ;;
  up|down|normal)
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
