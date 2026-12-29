#!/bin/sh
set -eu

version=$(dpkg-parsechangelog -S Version)+chip1
{
    printf 'mesa (%s) trixie; urgency=medium\n\n' "$version"
    printf '  * Build the PocketCHIP Lima and softpipe runtime.\n\n'
    printf ' -- PocketCHIP local build <root@localhost>  %s\n\n' "$(date -R)"
    cat debian/changelog
} > debian/changelog.new
mv debian/changelog.new debian/changelog

perl -00 -i -ne 'print if /^(Source:|Package: (libegl-mesa0|libgbm1|libgl1-mesa-dri|libglx-mesa0|mesa-libgallium)$)/m' debian/control
sed -i '/^ libvulkan1 /d' debian/control
sed -i '
    /^override_dh_auto_configure:/s/ rewrite_wrap_files//
    /merge-vulkan-driver-manifests/d
    /dh_installchangelogs -pmesa-common-dev/d
    /^override_dh_install:$/,/^override_dh_makeshlibs:$/{
        /^override_dh_makeshlibs:$/!d
    }
    s/-Dbuild-tests=true/-Dbuild-tests=false/
    /-Dtools=drm-shim/d
' debian/rules
echo "usr/lib/*/dri/*_dri.so" >> debian/libgl1-mesa-dri.install
cat >> debian/rules <<'RULES'

confflags_GALLIUM = -Dgallium-drivers=lima,softpipe -Dllvm=disabled
confflags_OSMESA = -Dosmesa=false
confflags_VALGRIND =
VULKAN_DRIVERS_LIST =
VULKAN_LAYERS_LIST =

RULES
printf "%s\n" "usr/include/*" "usr/lib/*/pkgconfig/*" "usr/lib/*/lib*.so" > debian/not-installed
DEB_BUILD_OPTIONS="nocheck noddebs parallel=$(nproc)" dpkg-buildpackage -aarmhf -B -nc -d -us -uc
