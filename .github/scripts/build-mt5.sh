#!/usr/bin/env bash
set -euxo pipefail
D="$PWD/app/src/main/assets"
mkdir -p "$D/libs" /tmp/r /tmp/tx /tmp/wine64
docker run --platform linux/arm64 --name rootfs -v "$PWD/sigsys.c:/s.c" alpine:3.21 sh -c 'apk add --no-cache tigervnc novnc websockify openbox tint2 pcmanfm xterm font-dejavu adwaita-icon-theme python3 curl && apk add --no-cache --virtual .b gcc musl-dev && gcc -shared -fPIC -O2 -o /usr/lib/sigsys.so /s.c && apk del .b'
docker export rootfs -o /tmp/r.tar
sudo tar -xf /tmp/r.tar -C /tmp/r
docker rm rootfs
docker run --platform linux/amd64 --name wine64root alpine:3.21 sh -c 'apk add --no-cache wine'
docker export wine64root -o /tmp/wine64.tar
sudo tar -xf /tmp/wine64.tar -C /tmp/wine64
docker rm wine64root
test -x /tmp/wine64/usr/bin/wine64
sudo rm -rf /tmp/wine64/usr/share/doc /tmp/wine64/usr/share/man /tmp/wine64/var/cache/apk
sudo mkdir -p /tmp/r/opt/wine64 /tmp/r/opt/mt5 /tmp/r/usr/local/bin /tmp/r/opt/scalper
sudo cp -a /tmp/wine64/. /tmp/r/opt/wine64/
docker run --platform linux/arm64 --rm -v "$PWD/app/src/main/assets:/out" alpine:3.21 sh -euxc '
  apk add --no-cache python3 git cmake make gcc g++ musl-dev linux-headers argp-standalone musl-obstack musl-fts libucontext musl-legacy-error musl-obstack-dev musl-fts-dev libucontext-dev
  git clone --depth 1 https://github.com/ptitSeb/box64.git /tmp/box64
  # Alpine uses musl, which does not expose glibc rwlock-kind extensions.
  sed -i "s/int kind = PTHREAD_RWLOCK_DEFAULT_NP;/int kind = 0;/" /tmp/box64/src/libtools/threads32.c
  sed -i "/pthread_rwlockattr_getkind_np(attr, \\&kind);/i\\        #ifdef __GLIBC__" /tmp/box64/src/libtools/threads32.c
  sed -i "/pthread_rwlockattr_getkind_np(attr, \\&kind);/a\\        #endif" /tmp/box64/src/libtools/threads32.c
  cmake -S /tmp/box64 -B /tmp/box64/build -DARM64=ON -DARM_DYNAREC=ON -DBAD_SIGNAL=ON -DCMAKE_BUILD_TYPE=Release
  cmake --build /tmp/box64/build --parallel 2
  B=$(find /tmp/box64 -type f -name box64 -perm -111 | head -1)
  test -n "$B"
  cp "$B" /out/box64
  cp -a /tmp/box64/x64lib /out/box64-x86_64-linux-gnu
'
sudo install -m 755 "$D/box64" /tmp/r/usr/local/bin/box64
sudo mkdir -p /tmp/r/usr/lib/box64-x86_64-linux-gnu
sudo cp -a "$D/box64-x86_64-linux-gnu/." /tmp/r/usr/lib/box64-x86_64-linux-gnu/
sudo rm -rf "$D/box64" "$D/box64-x86_64-linux-gnu"
sudo cp mt5/ASEP_XAU_Scalper.mq5 mt5/mt5-launch.sh /tmp/r/opt/mt5/
sudo chmod 755 /tmp/r/opt/mt5/mt5-launch.sh
sudo cp scalper/bot.py scalper/run-paper.sh /tmp/r/opt/scalper/
sudo chmod +x /tmp/r/opt/scalper/bot.py /tmp/r/opt/scalper/run-paper.sh
sudo bash slim.sh
sudo tar --hard-dereference --exclude='./dev/*' --exclude='./tmp/*' --exclude='./var/cache/apk/*' -czf "$D/rootfs.bin" -C /tmp/r .
sudo chown "$USER" "$D/rootfs.bin"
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
ls -lh "$D" "$D/libs"
