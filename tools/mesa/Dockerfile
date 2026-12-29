FROM debian:trixie AS source
RUN sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/debian.sources && \
    dpkg --add-architecture armhf && apt-get update && \
    apt-get install -y --no-install-recommends dpkg-dev ca-certificates
WORKDIR /build
RUN apt-get source mesa && mv mesa-*/ mesa

FROM source AS deps
RUN apt-get install -y --no-install-recommends crossbuild-essential-armhf debhelper \
    meson pkgconf:armhf pkgconf python3-mako python3-ply python3-yaml python3-pycparser \
    python3-setuptools flex bison wayland-protocols libwayland-bin \
    libdrm-dev:armhf libx11-dev:armhf libxxf86vm-dev:armhf libexpat1-dev:armhf \
    libxfixes-dev:armhf libxext-dev:armhf libx11-xcb-dev:armhf libxcb-dri2-0-dev:armhf \
    libxcb-glx0-dev:armhf libxcb-xfixes0-dev:armhf libxcb-dri3-dev:armhf \
    libxcb-present-dev:armhf libxcb-randr0-dev:armhf libxcb-shm0-dev:armhf \
    libxcb-sync-dev:armhf libxrandr-dev:armhf libxshmfence-dev:armhf libzstd-dev:armhf \
    libwayland-dev:armhf libwayland-egl-backend-dev:armhf zlib1g-dev:armhf libglvnd-core-dev:armhf

FROM deps AS build
RUN apt-get install -y --no-install-recommends libstdc++6:armhf
WORKDIR /build/mesa
COPY build.sh /build/
RUN sh ../build.sh
COPY verify.sh /build/
RUN sh ../verify.sh
FROM scratch
COPY --from=build /build/*.deb /
