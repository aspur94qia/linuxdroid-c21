#!/bin/sh
set -eu
unset LD_LIBRARY_PATH PROOT_LOADER
export DISPLAY=:1 HOME=/root PYTHONUNBUFFERED=1
export LD_PRELOAD=/usr/lib/sigsys.so
mkdir -p /tmp/.X11-unix /root/Desktop /root/.config/openbox /usr/local/bin /usr/share/applications
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
echo "nameserver 8.8.8.8" > /etc/resolv.conf

cat > /usr/local/bin/mt5 <<'MT5'
#!/bin/sh
exec /bin/sh /opt/mt5/mt5-launch.sh
MT5
chmod +x /usr/local/bin/mt5
cat > /usr/share/applications/mt5.desktop <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=MetaTrader 5
Comment=Start MT5 desktop terminal
Exec=/usr/local/bin/mt5
Icon=applications-internet
Terminal=false
DESKTOP
cp /usr/share/applications/mt5.desktop /root/Desktop/
chmod +x /root/Desktop/mt5.desktop

cat > /root/.config/openbox/menu.xml <<'MENU'
<openbox_menu xmlns="http://openbox.org/3.4/menu">
 <menu id="root-menu" label="LinuxDroid">
  <item label="MetaTrader 5"><action name="Execute"><command>/usr/local/bin/mt5</command></action></item>
  <item label="Exit"><action name="Exit"/></item>
 </menu>
</openbox_menu>
MENU

echo "$PW" | vncpasswd -f > /root/.pw
Xvnc :1 -nolock -extension GLX -geometry 600x1300 -depth 24 -localhost -rfbport 5901 -SecurityTypes VncAuth -PasswordFile /root/.pw >/tmp/xvnc.log 2>&1 &
X=$!
sleep 5
kill -0 "$X" || { echo "Xvnc gagal"; tail -20 /tmp/xvnc.log; exit 1; }
openbox >/tmp/openbox.log 2>&1 &
sleep 1
echo "LinuxDroid siap. Buka menu lalu pilih MetaTrader 5."
exec websockify --web /usr/share/novnc 127.0.0.1:6080 127.0.0.1:5901
