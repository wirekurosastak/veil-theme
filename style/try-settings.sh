#!/bin/bash
# System Settings opened in different ways.  settings-lab.sh NAME
S=/tmp/veil-style; NAME=$1; cd ~/veil-theme; export LAB=$NAME; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-$NAME
lab start || exit 1; echo "export QT_PLUGIN_PATH=$S/veil-build/plugins VEIL_DEBUG=1" >> $L/env
python3 -c "
import json,sys
d='$L/data/org.kde.syntax-highlighting/themes/'; import os; os.makedirs(d,exist_ok=True)
t=json.load(open('dist/org.kde.syntax-highlighting/themes/veil.theme')); t['metadata']['name']='Veil Glass'
for k,v in (('BackgroundColor',165),('IconBorder',219)): t['editor-colors'][k]='#%02x'%v+t['editor-colors'][k].lstrip('#')[-6:]
json.dump(t,open(d+'veil-glass.theme','w'))"; lab run sh -c 'kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Auto Color Theme Selection" --type bool false; kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Color Theme" "Veil Glass"'
lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Veil; mkdir -p $S/logs
place() { echo "for (const w of workspace.windowList()) if (w.normalWindow) w.frameGeometry = {x: $1, y: 60, width: $2, height: 620};" > $L/p.js; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/p.js p$RANDOM > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; sleep .8; }
shut() { echo 'for (const w of workspace.windowList()) if (w.normalWindow) w.closeWindow();' > $L/c.js; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/c.js c$RANDOM > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; sleep 1; }

step() { lab shot $S/$NAME-$1.png 1600x700+0+0 > /dev/null; }
if [ "$2" = wide ]; then     # both columns next to each other
    lab open systemsettings kcm_kscreen; sleep 1.2; place 40 1500; sleep 2; step 1                    # straight to a sub-page
    lab input at 110 111 wait 100 click wait 900 > /dev/null; step 2; shut                               # Back, or the first column
    lab open systemsettings; sleep 3; place 40 1500; lab input at 140 333 wait 100 click wait 1500 > /dev/null; step 3    # by hand
else
    lab open systemsettings; sleep 3.5; place 40 900; lab input at 140 333 wait 100 click wait 1500 > /dev/null; step 1   # by hand, late
    lab input at 110 111 wait 100 click wait 1200 > /dev/null; step 2; shut
    lab open systemsettings kcm_kscreen; sleep 3.5; place 40 900; lab input at 110 111 wait 100 click wait 1200 > /dev/null; step 3   # a sub-page, then Back
fi; lab stop
