# Arch because its FFmpeg and Mesa have all the decoders. hwdata is for naming GPUs in `probe`.
FROM docker.io/library/archlinux:latest AS build
RUN pacman -Syu --noconfirm --needed base-devel cmake pkgconf openssl curl expat util-linux-libs opus ffmpeg libva libnl \
    && pacman -Scc --noconfirm
COPY . /src
# The commit --version and the results name (CI passes it).
ARG GTC_COMMIT=dev
RUN cmake -S /src/client -B /build -DCMAKE_BUILD_TYPE=RelWithDebInfo -DGTC_COMMIT="$GTC_COMMIT" \
    && cmake --build /build -j"$(nproc)" \
    && cmake --install /build --prefix /usr/local

FROM docker.io/library/archlinux:latest
LABEL org.opencontainers.image.source=https://github.com/porkloin/gamestream-test-client
RUN pacman -Syu --noconfirm --needed openssl curl expat util-linux-libs opus ffmpeg libva libnl mesa intel-media-driver \
      libva-utils hwdata ca-certificates \
    && pacman -Scc --noconfirm
COPY --from=build /usr/local/bin/gamestream-test-client /usr/local/bin/
ENTRYPOINT ["gamestream-test-client"]
