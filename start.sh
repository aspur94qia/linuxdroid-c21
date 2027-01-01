unset LD_LIBRARY_PATH PROOT_LOADER
export DISPLAY=:1 HOME=/root PYTHONUNBUFFERED=1 LD_PRELOAD=/usr/lib/sigsys.so
A=/usr/share/applications
mkdir -p /opt/mt5 /usr/local/bin
cat > /usr/local/bin/mt5 <<'MT5'
#!/bin/sh
exec /bin/sh /opt/mt5/mt5-launch.sh
MT5
chmod +x /usr/local/bin/mt5
cat > "$A/mt5.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=MetaTrader 5
Comment=MT5 desktop via Wine and Box64
Exec=/usr/local/bin/mt5
Icon=applications-internet
Terminal=false
DESKTOP
mkdir -p /tmp/.X11-unix /root/Desktop /root/.config/openbox /root/.config/tint2 /usr/local/bin
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
echo "nameserver 8.8.8.8" > /etc/resolv.conf
echo "1 mulai"
echo "$PW" | vncpasswd -f > /root/.pw
Xvnc :1 -nolock -extension GLX -geometry 600x1300 -depth 24 -localhost -rfbport 5901 -SecurityTypes VncAuth -PasswordFile /root/.pw >/tmp/xvnc.log 2>&1 &
X=$!
sleep 8
kill -0 $X && echo "2 layar jalan" || { echo "2 layar MATI"; tail -8 /tmp/xvnc.log; }

cat > /usr/local/bin/ffox <<'X'
#!/bin/sh
export MOZ_DISABLE_CONTENT_SANDBOX=1 MOZ_DISABLE_GMP_SANDBOX=1 MOZ_DISABLE_RDD_SANDBOX=1 MOZ_DISABLE_SOCKET_PROCESS_SANDBOX=1 MOZ_WEBRENDER=0 MOZ_ACCELERATED=0 LIBGL_ALWAYS_SOFTWARE=1
exec /usr/bin/firefox --no-remote "$@"
X
chmod +x /usr/local/bin/ffox
printf '[Desktop Entry]\nType=Application\nName=Firefox\nIcon=firefox\nExec=/usr/local/bin/ffox %%u\n' > $A/ffox.desktop

APPS=""
for f in mt5 ffox xterm pcmanfm mousepad galculator netsurf-gtk netsurf; do
  [ -f $A/$f.desktop ] && APPS="$APPS $f"
done
echo "aplikasi:$APPS"
rm -f /root/Desktop/*.desktop
for f in $APPS; do cp $A/$f.desktop /root/Desktop/; chmod +x /root/Desktop/$f.desktop; done

{
echo '<openbox_menu xmlns="http://openbox.org/3.4/menu"><menu id="root-menu" label="Menu">'
for f in $APPS; do
  C=$(grep -m1 '^Exec=' $A/$f.desktop | cut -d= -f2- | sed 's/ *%[a-zA-Z]//g')
  echo "<item label=\"$f\"><action name=\"Execute\"><command>$C</command></action></item>"
done
echo '</menu></openbox_menu>'
} > /root/.config/openbox/menu.xml

{
echo 'rounded = 0'
echo 'border_width = 0'
echo 'background_color = #1e293b 100'
echo 'border_color = #000000 0'
echo 'panel_items = LTSC'
echo 'panel_size = 100% 56'
echo 'panel_position = bottom center horizontal'
echo 'panel_background_id = 1'
echo 'taskbar_mode = single_desktop'
echo 'launcher_icon_size = 44'
echo 'launcher_padding = 6 6 8'
echo 'time1_format = %H:%M'
echo 'time1_font = Sans 12'
echo 'clock_font_color = #ffffff 100'
for f in $APPS; do echo "launcher_item_app = $A/$f.desktop"; done
} > /root/.config/tint2/tint2rc

openbox &
sleep 2
tint2 -c /root/.config/tint2/tint2rc >/tmp/tint2.log 2>&1 &
pcmanfm --desktop &
echo "3 web mulai"
websockify -v --web /usr/share/novnc 127.0.0.1:6080 127.0.0.1:5901
echo "web BERHENTI kode $?"
