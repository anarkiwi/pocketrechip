#!/bin/sh
set -eu
cd /build
version=$(dpkg-parsechangelog -lmesa/debian/changelog -S Version)
set -- ./*.deb
test "$#" -eq 5
for name in libegl-mesa0 libgbm1 libgl1-mesa-dri libglx-mesa0 mesa-libgallium; do
    deb=${name}_${version}_armhf.deb
    echo "Checking $deb"
    test "$(dpkg-deb -f "$deb" Architecture)" = armhf
    deps=$(dpkg-deb -f "$deb" Depends)
    case "$deps" in
        *libllvm*|*libvulkan*) echo "$deps" >&2; exit 1 ;;
    esac
    dpkg-deb -x "$deb" runtime
done

cd runtime/usr/lib/arm-linux-gnueabihf
for file in libEGL_mesa.so.0 libGLX_mesa.so.0 libgbm.so.1 gbm/dri_gbm.so \
            "libgallium-$version.so" dri/lima_dri.so dri/sun4i-drm_dri.so dri/swrast_dri.so; do
    test -s "$file"
    dynamic=$(arm-linux-gnueabihf-readelf -d "$file")
    case "$dynamic" in
        *libLLVM*|*libvulkan*) echo "Unexpected dependency in $file" >&2; exit 1 ;;
    esac
done
