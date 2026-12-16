export DISPLAY=:1 HOME=/root
C=/root/.config/xfce4/xfconf/xfce-perchannel-xml
mkdir -p /tmp/.X11-unix $C
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
cat > $C/xfce4-panel.xml <<'X'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
 <property name="configver" type="int" value="2"/>
 <property name="panels" type="array">
  <value type="int" value="1"/>
  <property name="panel-1" type="empty">
   <property name="position" type="string" value="p=10;x=0;y=0"/>
   <property name="position-locked" type="bool" value="true"/>
   <property name="length" type="uint" value="100"/>
   <property name="size" type="uint" value="40"/>
   <property name="plugin-ids" type="array">
    <value type="int" value="1"/>
    <value type="int" value="2"/>
    <value type="int" value="3"/>
    <value type="int" value="4"/>
    <value type="int" value="5"/>
   </property>
  </property>
 </property>
 <property name="plugins" type="empty">
  <property name="plugin-1" type="string" value="applicationsmenu"/>
  <property name="plugin-2" type="string" value="tasklist"/>
  <property name="plugin-3" type="string" value="separator">
   <property name="expand" type="bool" value="true"/>
   <property name="style" type="uint" value="0"/>
  </property>
  <property name="plugin-4" type="string" value="systray"/>
  <property name="plugin-5" type="string" value="clock"/>
 </property>
</channel>
X
cat > $C/xsettings.xml <<'X'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
 <property name="Net" type="empty">
  <property name="ThemeName" type="string" value="Arc"/>
  <property name="IconThemeName" type="string" value="Papirus"/>
 </property>
</channel>
X
echo "$PW" | vncpasswd -f > /root/.pw
Xvnc :1 -geometry 450x1000 -depth 24 -localhost -rfbport 5901 -SecurityTypes VncAuth -PasswordFile /root/.pw &
sleep 5
dbus-launch --exit-with-session startxfce4 &
exec websockify --web /usr/share/novnc 127.0.0.1:6080 127.0.0.1:5901
