#!/usr/bin/env bash
set -euxo pipefail
D="$PWD/app/src/main/assets"
R="$PWD/app/build/outputs"
mkdir -p "$D/libs" "$R" /tmp/r /tmp/tx /tmp/wine64
docker run --platform linux/arm64 --name rootfs -v "$PWD/sigsys.c:/s.c" alpine:3.21 sh -c 'apk add --no-cache tigervnc novnc websockify openbox font-dejavu curl && apk add --no-cache --virtual .b gcc musl-dev && gcc -shared -fPIC -O2 -o /usr/lib/sigsys.so /s.c && apk del .b'
docker export rootfs -o /tmp/r.tar
sudo tar -xf /tmp/r.tar -C /tmp/r
docker rm rootfs
docker run --platform linux/amd64 --name wine64root alpine:3.21 sh -c 'apk add --no-cache wine'
docker export wine64root -o /tmp/wine64.tar
sudo tar -xf /tmp/wine64.tar -C /tmp/wine64
docker rm wine64root
test -x /tmp/wine64/usr/bin/wine64
sudo rm -rf /tmp/wine64/usr/share/doc /tmp/wine64/usr/share/man /tmp/wine64/var/cache/apk
sudo mkdir -p /tmp/r/opt/wine64 /tmp/r/opt/mt5 /tmp/r/usr/local/bin
sudo cp -a /tmp/wine64/. /tmp/r/opt/wine64/
mkdir -p "$RUNNER_TEMP/box64-source"
docker run --platform linux/arm64 --rm -v "$RUNNER_TEMP/box64-source:/cache" -v "$D:/out" ubuntu:24.04 bash -euxc '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y --no-install-recommends ca-certificates build-essential cmake git python3 pkg-config libunwind-dev libssl-dev libcurl4-openssl-dev libx11-dev libxext-dev libxrender-dev libxinerama-dev libxcursor-dev libxi-dev libxrandr-dev libxfixes-dev libxcomposite-dev libxdamage-dev libxss-dev libxtst-dev libasound2-dev libpulse-dev libudev-dev libgl-dev libvulkan-dev libwayland-dev libdbus-1-dev libfontconfig1-dev libfreetype-dev
  if [ ! -d /cache/box64/.git ]; then
    rm -rf /cache/box64
    git clone --branch v0.4.6 --depth 1 https://github.com/ptitSeb/box64.git /cache/box64
  fi
  rm -rf /cache/box64/build
  cmake -S /cache/box64 -B /cache/box64/build -DARM64=ON -DARM_DYNAREC=ON -DBAD_SIGNAL=ON -DCMAKE_BUILD_TYPE=Release
  cmake --build /cache/box64/build --parallel 2
  B=$(find /cache/box64/build -type f -name box64 -perm -111 | head -1)
  test -n "$B"
  cp "$B" /out/box64
  cp -a /cache/box64/x64lib /out/box64-x86_64-linux-gnu
'
sudo install -m 755 "$D/box64" /tmp/r/usr/local/bin/box64
sudo mkdir -p /tmp/r/usr/lib/box64-x86_64-linux-gnu
sudo cp -a "$D/box64-x86_64-linux-gnu/." /tmp/r/usr/lib/box64-x86_64-linux-gnu/
sudo rm -rf "$D/box64" "$D/box64-x86_64-linux-gnu"
sudo cp mt5/ASEP_XAU_Scalper.mq5 mt5/mt5-launch.sh /tmp/r/opt/mt5/
sudo chmod 755 /tmp/r/opt/mt5/mt5-launch.sh
sudo bash slim.sh
sudo tar --hard-dereference --exclude='./dev/*' --exclude='./tmp/*' --exclude='./var/cache/apk/*' -czf "$R/runtime.tar.gz" -C /tmp/r .
sudo chown "$USER" "$R/runtime.tar.gz"
cp start.sh "$D/"
T=https://packages.termux.dev/apt/termux-main/pool/main
for u in proot:p/proot libtalloc:libt/libtalloc libandroid-shmem:liba/libandroid-shmem libandroid-support:liba/libandroid-support; do
  P=${u%%:*}; Q=${u#*:}
  N=$(curl -fsSL "$T/$Q/" | grep -o "${P}_[^\"]*aarch64\\.deb" | sort -V | tail -1)
  curl -fsSL "$T/$Q/$N" -o /tmp/x.deb
  dpkg-deb -x /tmp/x.deb /tmp/tx
done
cp "$(find /tmp/tx -name proot -type f | head -1)" "$D/proot"
cp "$(find /tmp/tx -path '*libexec/proot/loader' -type f | head -1)" "$D/loader"
cp "$(find /tmp/tx -name 'libtalloc.so.2*' -type f | head -1)" "$D/libs/libtalloc.so.2"
cp "$(find /tmp/tx -name 'libandroid-shmem.so' -type f | head -1)" "$D/libs/libandroid-shmem.so"
cp "$(find /tmp/tx -name 'libandroid-support.so' -type f | head -1)" "$D/libs/libandroid-support.so"
ls -lh "$D" "$D/libs" "$R/runtime.tar.gz"
