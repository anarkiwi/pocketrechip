#!/bin/bash
# ssh pocketchip sudo -n bash -s -- 5 < tools/mesa/windows.sh
set -euo pipefail
count=${1:-5}
if [[ ! $count =~ ^[1-9][0-9]*$ ]]; then
    echo 'Usage: windows.sh [count [x64 options...]]' >&2
    exit 2
fi
if (( $# )); then shift; fi
wm=$(pgrep -xo x-window-manage)
server=$(pgrep -xo Xorg)
display=(sudo -u chip env DISPLAY=:0)
while IFS= read -r -d '' setting; do
    if [[ $setting == G_RESOURCE_OVERLAYS=* ]]; then
        display+=("$setting")
        break
    fi
done < "/proc/$wm/environ"
if pgrep -xu chip x64 >/dev/null; then
    echo 'VICE already running' >&2
    exit 1
fi

sample() {
    awk -v iteration="$1" -v elapsed="$SECONDS" '
        FILENAME==ARGV[1] { wm[$1]=$2 }
        FILENAME==ARGV[2] { x[$1]=$2 }
        FILENAME==ARGV[3] { mem[$1]=$2 }
        END {
            print iteration, elapsed, wm["Pss:"], wm["Pss_Anon:"], wm["Pss_Shmem:"],
                  x["Pss:"], mem["Shmem:"], mem["Unevictable:"], mem["MemAvailable:"]
        }' "/proc/$wm/smaps_rollup" "/proc/$server/smaps_rollup" /proc/meminfo
}
before=$("${display[@]}" xprop -root _NET_CLIENT_LIST)
echo 'launch seconds wm_pss wm_anon wm_shmem x_pss shmem unevictable available (KiB)'
sample 0
for ((i=1; i<=count; i++)); do
    rc=0
    log=$("${display[@]}" timeout 90 x64 -default +sound -VICIIvsync +VICIIdsize \
        -VICIIfilter 0 -limitcycles 1000000 "$@" 2>&1) || rc=$?
    if (( rc > 1 )) || [[ $log != *'cycle limit reached'* || $log != *Mali400* ]]; then
        echo "$log" >&2
        exit 1
    fi
    after=$("${display[@]}" xprop -root _NET_CLIENT_LIST)
    if [[ $after != "$before" ]]; then
        echo "Desktop client list changed after launch $i" >&2
        exit 1
    fi
    sample "$i"
done
