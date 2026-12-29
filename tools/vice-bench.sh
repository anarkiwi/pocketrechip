#!/bin/bash
# ssh pocketchip sudo -n bash -s -- 10000000 [command args...] < tools/vice-bench.sh
set -euo pipefail
cycles=${1:?Usage: vice-bench.sh cycles [command args...]}
[[ $cycles =~ ^[1-9][0-9]*$ ]] || exit 2
shift
if (( $# == 0 )); then
    set -- /usr/bin/x64 -default -pal -fullscreen -VICIIvsync +VICIIdsize \
        -VICIIfilter 0 -sound -sounddev alsa -soundarg default \
        -soundrate 22050 -soundoutput 1
fi
if pgrep -xu chip x64 >/dev/null; then
    echo 'VICE already running' >&2
    exit 1
fi
display=(sudo -u chip env POCKETCHIP_VICE_STATS=1 DISPLAY=:0 LC_ALL=C "XDG_RUNTIME_DIR=/run/user/$(id -u chip)")
state=$("${display[@]}" xset q)
read -r saver cycle < <(awk '/timeout:/ {print $2, $4}' <<< "$state")
monitor=$(awk '/Monitor is/ {print tolower($3)}' <<< "$state")
mapfile -t pollers < <(pgrep -u chip -x -r R,S,D pocketchip-load || true)
restore_display() {
    if (( ${#pollers[@]} )); then
        kill -CONT "${pollers[@]}" || true
    fi
    "${display[@]}" xset s "$saver" "$cycle"
    if [[ $state == *'DPMS is Enabled'* ]]; then
        "${display[@]}" xset +dpms dpms force "$monitor"
    fi
}
trap restore_display EXIT
trap 'exit 130' INT TERM HUP
if (( ${#pollers[@]} )); then
    kill -STOP "${pollers[@]}"
fi
if [[ -n $monitor ]]; then
    "${display[@]}" xset dpms force on -dpms
fi
"${display[@]}" xset s off
icons=/etc/X11/Xsession.d/55pocketchip-vice-icons
if [[ -r $icons ]]; then
    # shellcheck source=/dev/null
    source "$icons"
    display+=("G_RESOURCE_OVERLAYS=${G_RESOURCE_OVERLAYS:-}")
fi

echo "Running $* -limitcycles $cycles" >&2
shopt -s lastpipe
start="" end="" status=0 log=""
"${display[@]}" timeout -k 5 300 stdbuf -oL -eL "$@" -limitcycles "$cycles" 2>&1 |
    while IFS= read -r line; do
        case $line in
            *'Main CPU: starting'*) read -r start _ < /proc/uptime ;;
            *'cycle limit reached.'*) read -r end _ < /proc/uptime ;;
            Sound:*|"VICE stats:"*) echo "$line" >&2 ;;
        esac
        log+="$line"$'\n'
    done || status=$?
if (( status > 1 )) || [[ -z $start || -z $end || $log != *'Sound: Opened device'* || $log == *'Sound=0'* ]]; then
    echo "$log" >&2
    exit 1
fi
awk -v cycles="$cycles" -v start="$start" -v end="$end" '
    BEGIN {
        seconds = end - start
        if (seconds <= 0) exit 1
        printf "cycles=%s seconds=%.2f overall_PAL_speed=%.2f%%\n", cycles, seconds, 100 * cycles / (985248 * seconds)
    }'
