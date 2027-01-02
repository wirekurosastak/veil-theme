#!/bin/bash
# The Veil style in a test session.  style-lab.sh NAME WALLPAPER(veil|#color) [VAR=VALUE...]
S=/tmp/veil-style; NAME=$1; WALL=$2; shift 2
cd ~/veil-theme; export LAB=$NAME; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-$NAME
lab start || exit 1
H=$(lab run printenv HOME); for f in Documents/{Budget.ods,Letter.odt,Notes.md}; do echo > "$H/$f"; done; cp frames.py "$H/Documents/"
echo "export QT_PLUGIN_PATH=$S/veil-build/plugins $*" >> $L/env
python3 -c "
import json,sys
d='$L/data/org.kde.syntax-highlighting/themes/'; import os; os.makedirs(d,exist_ok=True)
t=json.load(open('dist/org.kde.syntax-highlighting/themes/veil.theme')); t['metadata']['name']='Veil Glass'
for k,v in (('BackgroundColor',165),('IconBorder',219)): t['editor-colors'][k]='#%02x'%v+t['editor-colors'][k].lstrip('#')[-6:]
json.dump(t,open(d+'veil-glass.theme','w'))"; lab run sh -c 'kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Auto Color Theme Selection" --type bool false; kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Color Theme" "Veil Glass"'
lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Veil; printf '[Style]\nMenuOpacity=60\n' > $L/config/breezerc
[ "$WALL" = veil ] || lab run qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "desktops().forEach(function(d){ d.wallpaperPlugin = 'org.kde.color'; d.currentConfigGroup = ['Wallpaper','org.kde.color','General']; d.writeConfig('Color', '$WALL'); });" > /dev/null
for i in $(seq 20); do [ "$(lab run kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" = Veil.profile ] && break; sleep .2; done
cp store/pictures/1-menu.png "$H/Pictures/view.png"; (cd "$H" && zip -q Documents/pack.zip Documents/*.md Documents/*.py)
lab open plasma-systemmonitor; lab open gwenview "$H/Pictures"; sleep .5; lab open plasma-discover; lab open ark "$H/Documents/pack.zip"; sleep .5; lab open kinfocenter; lab open okular; sleep 5
echo 'const spots = {"systemmonitor": [20,20,620,490], "gwenview": [650,20,620,490], "discover": [1280,20,400,490], "ark": [20,525,620,490], "kinfocenter": [650,525,620,490], "okular": [1280,525,620,490]}; for (const w of workspace.windowList()) for (const k in spots) if (String(w.resourceClass).includes(k)) w.frameGeometry = {x: spots[k][0], y: spots[k][1], width: spots[k][2], height: spots[k][3]};' > $L/place.js
lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/place.js place > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; sleep 1.5
lab shot $S/$NAME.png > /dev/null; lab input at 1480 260 wait 100 key 1 wait 500 at 1300 72 wait 200 click wait 1200 > /dev/null; lab shot $S/$NAME-narrow.png > /dev/null; mkdir -p $S/logs; cp $L/{plasma-systemmonitor,gwenview,plasma-discover,ark,kinfocenter,okular}.log $S/logs/ 2>/dev/null
for p in $(grep -lszx "XDG_RUNTIME_DIR=$L/run" /proc/[0-9]*/environ 2>/dev/null | cut -d/ -f3); do grep -q 'styles/veil.so' /proc/$p/maps 2>/dev/null && cat /proc/$p/comm; done | sort -u | tr '\n' ' '; echo
lab stop
