export DISPLAY=:1 HOME=/root PYTHONUNBUFFERED=1 LD_PRELOAD=/usr/lib/sigsys.so
mkdir -p /tmp/.X11-unix /root/Desktop
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
echo "1 mulai"
echo "$PW" | vncpasswd -f > /root/.pw
Xvnc :1 -nolock -extension GLX -geometry 450x1000 -depth 24 -localhost -rfbport 5901 -SecurityTypes VncAuth -PasswordFile /root/.pw >/tmp/xvnc.log 2>&1 &
X=$!
sleep 8
kill -0 $X && echo "2 layar jalan" || { echo "2 layar MATI"; tail -8 /tmp/xvnc.log; }
printf '[Desktop Entry]\nType=Application\nName=Terminal\nIcon=utilities-terminal\nExec=xterm -maximized\n' > /root/Desktop/term.desktop
openbox &
tint2 &
pcmanfm --desktop &
echo "3 web mulai"
websockify -v --web /usr/share/novnc 127.0.0.1:6080 127.0.0.1:5901
echo "web BERHENTI kode $?"
