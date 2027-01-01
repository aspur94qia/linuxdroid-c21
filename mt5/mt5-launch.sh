#!/bin/sh
set -eu
export HOME=/root
export WINEPREFIX=/root/.wine-mt5
export WINEARCH=win64
export BOX64_LOG=0
export BOX64_LD_LIBRARY_PATH=/opt/wine64/lib:/opt/wine64/usr/lib:/opt/wine64/usr/lib/wine
BOX64=/usr/local/bin/box64
WINE=/opt/wine64/usr/bin/wine64
METAEDITOR=""
TERMEXE=""
mkdir -p "$WINEPREFIX"
if [ ! -x "$BOX64" ] || [ ! -e "$WINE" ]; then
  echo "Komponen Box64/Wine tidak lengkap."
  exit 1
fi
if [ ! -f "$WINEPREFIX/drive_c/Program Files/MetaTrader 5/terminal64.exe" ]; then
  echo "Mengunduh installer resmi MetaTrader 5..."
  mkdir -p /opt/mt5
  curl -fL --retry 3 "https://download.mql5.com/cdn/web/metaquotes.software.corp/mt5/mt5setup.exe" -o /opt/mt5/mt5setup.exe
  echo "Menjalankan installer MT5. Selesaikan wizard instalasi di jendela yang muncul."
  "$BOX64" "$WINE" /opt/mt5/mt5setup.exe
  echo "Setelah instalasi selesai, tekan ikon MetaTrader 5 lagi."
  exit 0
fi
MTDIR="$WINEPREFIX/drive_c/Program Files/MetaTrader 5"
mkdir -p "$MTDIR/MQL5/Experts"
cp -f /opt/mt5/ASEP_XAU_Scalper.mq5 "$MTDIR/MQL5/Experts/ASEP_XAU_Scalper.mq5"
METAEDITOR="$MTDIR/metaeditor64.exe"
TERMEXE="$MTDIR/terminal64.exe"
if [ -f "$METAEDITOR" ]; then
  echo "Mengompilasi EA ASEP_XAU_Scalper..."
  "$BOX64" "$WINE" "$METAEDITOR" '/compile:C:\\Program Files\\MetaTrader 5\\MQL5\\Experts\\ASEP_XAU_Scalper.mq5' '/log:Z:\\tmp\\asep-ea-compile.log' || true
fi
echo "Membuka MT5. Login ke akun broker, buka chart XAUUSD M5, lalu pasang EA ASEP_XAU_Scalper."
exec "$BOX64" "$WINE" "$TERMEXE" /portable
