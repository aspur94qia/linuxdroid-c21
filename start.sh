export DISPLAY=:1 HOME=/root LANG=C.UTF-8
X=/root/.config/xfce4/xfconf/xfce-perchannel-xml
P=/root/.config/xfce4/panel
mkdir -p /tmp/.X11-unix $X $P/launcher-2 $P/launcher-3
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
echo "nameserver 8.8.8.8" > /etc/resolv.conf
echo 'APT::Sandbox::User "root";' > /etc/apt/apt.conf.d/99proot
printf '[Desktop Entry]\nType=Application\nName=Terminal\nIcon=utilities-terminal\nExec=xfce4-terminal --maximize\n' > $P/launcher-2/t.desktop
printf '[Desktop Entry]\nType=Application\nName=File\nIcon=system-file-manager\nExec=thunar\n' > $P/launcher-3/f.desktop
cat > $X/xfce4-panel.xml <<'X'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
 <property name="configver" type="int" value="2"/>
 <property name="panels" type="array">
  <value type="int" value="1"/>
  <value type="int" value="2"/>
  <property name="panel-1" type="empty">
   <property name="position" type="string" value="p=6;x=0;y=0"/>
   <property name="position-locked" type="bool" value="true"/>
   <property name="length" type="uint" value="100"/>
   <property name="size" type="uint" value="32"/>
   <property name="plugin-ids" type="array">
    <value type="int" value="4"/>
    <value type="int" value="5"/>
    <value type="int" value="6"/>
   </property>
  </property>
  <property name="panel-2" type="empty">
   <property name="position" type="string" value="p=5;x=0;y=0"/>
   <property name="position-locked" type="bool" value="true"/>
   <property name="mode" type="uint" value="1"/>
   <property name="length" type="uint" value="100"/>
   <property name="size" type="uint" value="56"/>
   <property name="plugin-ids" type="array">
    <value type="int" value="1"/>
    <value type="int" value="2"/>
    <value type="int" value="3"/>
   </property>
  </property>
 </property>
 <property name="plugins" type="empty">
  <property name="plugin-1" type="string" value="applicationsmenu">
   <property name="show-button-title" type="bool" value="false"/>
  </property>
  <property name="plugin-2" type="string" value="launcher">
   <property name="items" type="array"><value type="string" value="t.desktop"/></property>
  </property>
  <property name="plugin-3" type="string" value="launcher">
   <property name="items" type="array"><value type="string" value="f.desktop"/></property>
  </property>
  <property name="plugin-4" type="string" value="tasklist"/>
  <property name="plugin-5" type="string" value="separator">
   <property name="expand" type="bool" value="true"/>
   <property name="style" type="uint" value="0"/>
  </property>
  <property name="plugin-6" type="string" value="clock"/>
 </property>
</channel>
X
cat > $X/xsettings.xml <<'X'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
 <property name="Net" type="empty">
  <property name="ThemeName" type="string" value="Yaru-dark"/>
  <property name="IconThemeName" type="string" value="Yaru"/>
 </property>
 <property name="Gtk" type="empty">
  <property name="FontName" type="string" value="DejaVu Sans 11"/>
 </property>
</channel>
X
echo "$PW" | tigervncpasswd -f > /root/.pw
chmod 600 /root/.pw
Xtigervnc :1 -geometry 450x1000 -depth 24 -localhost -rfbport 5902 -SecurityTypes VncAuth -PasswordFile /root/.pw &
sleep 8
dbus-launch --exit-with-session startxfce4 &
exec websockify --web /usr/share/novnc 127.0.0.1:6081 127.0.0.1:5902
