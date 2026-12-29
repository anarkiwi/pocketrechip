# PocketCHIP Mesa

The [x-chip-deb-repo Mesa component](https://github.com/anarkiwi/x-chip-deb-repo/blob/master/docs/mesa.md)
provides matching armhf runtime packages for Lima, KMSRO and softpipe.
Use the sibling repository for builds and installation. The standard image
continues to use Debian Mesa.

Check the active renderer, loaded Gallium library, Xorg memory and LLVM
mappings over SSH with passwordless sudo on the PocketCHIP.

```sh
ssh pocketchip sudo -n sh -s < tools/mesa/inspect.sh
```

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

## Repeated VICE launches

Use an idle PocketCHIP desktop with the device's own C64 ROMs and
`pocketchip-configs` 1.2 or later. Start a fresh X session after updating.

```sh
ssh pocketchip sudo -n bash -s -- 5 < tools/mesa/windows.sh
ssh pocketchip2 sudo -n bash -s -- 5 -fullscreen < tools/mesa/windows.sh
```

The script uses the window manager's GLib resource overlays, launches
`x64` with sound off and records memory at baseline and after each exit.
`wm_shmem` is Awesome's proportional share of shared memory.
`unevictable` covers the whole system, including pinned GPU buffers.
It overlaps with `shmem` and cannot be added to it.

VICE 3.9 supplies a 1024×1024 C64 icon via GTK. Awesome can copy its
WM_HINTS pixmap even when the client has no `_NET_WM_ICON`. The
[session hook](https://github.com/anarkiwi/pocketchip-configs/pull/2)
selects VICE's own 48×48 icons using GLib resource overlays. For manual
launches outside Xsession, source
`/etc/X11/Xsession.d/55pocketchip-vice-icons` as the desktop user first.

With stock icons, five launches on each board added 20 MiB of shared
memory to Awesome and left about 208 MiB unevictable system-wide.
With just the C64 icon substituted, Awesome's shared PSS stayed at
12 KiB and unevictable memory stayed below 17 MiB during 12 launches
per board. These measurements cover the VICE workload only.
