#!/bin/sh
# Usage: ssh pocketchip sudo -n sh -s < tools/mesa/inspect.sh
set -eu

hostname
dpkg-query -W mesa-libgallium

pid=$(pgrep -xo Xorg)
nsenter -t "$pid" -m -- sudo -u chip env DISPLAY=:0 MESA_SHADER_CACHE_DISABLE=true glxinfo -B
awk '/libgallium-/{print "Xorg Gallium:", $NF; exit}' "/proc/$pid/maps"
awk '
/^[[:xdigit:]]+-[[:xdigit:]]+ / { llvm = /\/libLLVM[^/ ]*\.so/; mappings += llvm }
$1 == "Pss:"           { pss += $2; if (llvm) llvm_pss += $2 }
$1 == "Private_Dirty:" { dirty += $2; if (llvm) llvm_dirty += $2 }
END {
    printf "Xorg: PSS %d KiB, Private_Dirty %d KiB\n", pss, dirty
    printf "  LLVM (%d mappings): PSS %d KiB, Private_Dirty %d KiB\n", mappings, llvm_pss, llvm_dirty
}' "/proc/$pid/smaps"

grep -E '^(MemTotal|MemAvailable|Shmem|Unevictable):' /proc/meminfo
df -k /
