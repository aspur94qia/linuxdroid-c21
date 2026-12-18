cd /tmp/r
rm -rf usr/share/man usr/share/doc usr/share/gtk-doc usr/share/locale usr/include var/cache/apk/*
rm -rf usr/lib/python3*/site-packages/numpy usr/lib/libopenblas* usr/lib/python3*/test
find . -name '__pycache__' -type d -prune -exec rm -rf {} +
mkdir /tmp/aside
mv usr/lib/llvm* usr/lib/libLLVM* /tmp/aside/ 2>/dev/null
if chroot /tmp/r /usr/bin/Xvnc -version; then
  echo "LLVM dibuang"
else
  cp -a /tmp/aside/. usr/lib/
  echo "LLVM dipertahankan"
fi
du -sh /tmp/r
