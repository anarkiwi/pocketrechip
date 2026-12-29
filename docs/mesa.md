# PocketCHIP Mesa trial

Build five matching armhf runtime packages from Debian trixie's Mesa source
on an amd64 Docker host. The build keeps Lima, KMSRO and softpipe. It excludes
LLVM and Vulkan. These packages are for a local experiment on the PocketCHIP.

```sh
docker build --pull --no-cache --output type=local,dest=cache/mesa-trial tools/mesa
ssh pocketchip sudo -n sh -s < tools/mesa/inspect.sh
```

Use a fresh output directory for each build. The Docker build checks Debian
symbols, runtime dependencies and the Lima, sun4i-drm and software driver
entry points. Cross compilation skips Mesa's own runtime tests.

## Try a client without installing packages

On a PocketCHIP with the desktop running, extract the five packages into an
empty directory as the desktop user. Run these commands there.

```sh
for package in ./*.deb; do dpkg-deb -x "$package" . || exit 1; done
lib=$PWD/usr/lib/arm-linux-gnueabihf
(
    export DISPLAY=:0 LD_LIBRARY_PATH="$lib" LIBGL_DRIVERS_PATH="$lib/dri" GBM_BACKENDS_PATH="$lib/gbm"
    glxinfo -B
    LIBGL_ALWAYS_SOFTWARE=true glxinfo -B
)
```

Check for the `+chip1` version, accelerated Mali400 and then softpipe. This
leaves Xorg using its existing libraries. Review the full package transaction
with `apt-get -s install ./*.deb mesa-vulkan-drivers- libllvm19- libz3-4-`.
An installed `mesa-va-drivers` requires stock Gallium and its removal can also
remove `va-driver-all`.

## Desktop trial

On one board, the five packages were extracted under `/run`. A temporary
greetd service override bound a private loader cache and the candidate DRI
and GBM directories into the desktop's mount namespace. The stock comparison
used the same board after removing the override and restarting the desktop.
Both runs used Mesa 25.0.7-2+deb13u1 as the base and reported Mali400 glamor.

| Combined Xorg and client PSS (KiB) | Debian | Lima build |
|---|---:|---:|
| glxgears, 160×120, second FPS report | 51,553 | 29,933 |
| VICE, main CPU startup | 87,138 | 64,929 |

Read PSS from each process's `/proc/PID/smaps_rollup`. The VICE workload used
device-local ROMs and the following command.

```sh
x64 -default +sound -VICIIvsync +VICIIdsize -VICIIfilter 0 -limitcycles 10000000
```

These are single-run process memory snapshots. The candidate files were
backed by tmpfs. System-wide free memory, flash savings, audio performance
and long-session stability need separate tests with installed packages.
