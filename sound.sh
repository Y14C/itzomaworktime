#!/bin/bash
# Plays the voice of a line: sound.sh <seconds> <line number> (Brain.qml runs it). It looks for line-<number>*.<any
# audio type> in ~/.local/share/sounds/itzomaworktime/ (your own voices), then in the sounds/ folder here. Without either
# it plays the system's alarm clock. A voice plays twice, at the start and halfway (once if it is longer than half the
# time); the alarm clock repeats. If the output is muted or at 0%, it plays at 50% and the volume and mute are put back
# afterwards, unless they were changed meanwhile.
seconds=${1:-10}
[[ $seconds =~ ^[0-9]+(\.[0-9]+)?$ ]] || exit 2
line=${2:-1}
[[ $line =~ ^[0-9]+$ ]] || exit 2

export LC_ALL=C   # a point in every number
sound=/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga
recording=""
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
for file in {"$HOME/.local/share/sounds/itzomaworktime","$here/sounds"}/line-"$line"[-.]*; do
  [[ -f $file && $file =~ \.(wav|mp3|m4a|ogg|oga|opus|flac)$ ]] && { sound=$file; recording=1; break; }
done

sink=@DEFAULT_AUDIO_SINK@
state() { LC_ALL=C wpctl get-volume "$sink" 2>/dev/null; }   # "Volume: 0.70" or "Volume: 0.70 [MUTED]"
before=$(state)
volume=$(awk '{print $2}' <<<"$before")
raised=""

finish() {
  trap - EXIT TERM INT HUP
  [[ -n ${player:-} ]] && kill "$player" 2>/dev/null
  if [[ -n $raised && $(state) == "$raised" ]]; then
    wpctl set-volume "$sink" "$volume"
    [[ $before == *MUTED* ]] && wpctl set-mute "$sink" 1
  fi
  exit 0
}
trap finish EXIT TERM INT HUP

if [[ -n $volume && ( $before == *MUTED* || $volume == 0.00 ) ]]; then
  wpctl set-volume "$sink" 0.5
  wpctl set-mute "$sink" 0
  raised=$(state)
fi

play() {   # <seconds at most> <repeats>
  timeout "$1" mpv --no-config --load-scripts=no --no-video --no-terminal --loop-file="$2" \
    ${GET_TO_WORK_AO:+--ao="$GET_TO_WORK_AO"} -- "$sound" &
  player=$!
  wait "$player"
}

if [[ -z $recording ]]; then
  play "$seconds" inf
else
  half=$(awk -v s="$seconds" 'BEGIN { print s / 2 }')
  begin=$EPOCHREALTIME
  play "$seconds" no
  rest=$(awk -v a="$begin" -v b="$EPOCHREALTIME" -v h="$half" 'BEGIN { r = h - (b - a); if (r > 0) print r }')
  if [[ -n $rest ]]; then
    sleep "$rest" &
    player=$!
    wait "$player"
    play "$half" no
  fi
fi
