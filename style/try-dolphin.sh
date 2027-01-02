#!/bin/bash
S=/tmp/veil-style; cd ~/veil-theme; export LAB=dol; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-dol
lab start || exit 1; H=$(lab run printenv HOME); echo "export QT_PLUGIN_PATH=$S/veil-build/plugins" >> $L/env; python3 -c "
import json,sys
d='$L/data/org.kde.syntax-highlighting/themes/'; import os; os.makedirs(d,exist_ok=True)
t=json.load(open('dist/org.kde.syntax-highlighting/themes/veil.theme')); t['metadata']['name']='Veil Glass'
for k,v in (('BackgroundColor',165),('IconBorder',219)): t['editor-colors'][k]='#%02x'%v+t['editor-colors'][k].lstrip('#')[-6:]
json.dump(t,open(d+'veil-glass.theme','w'))"; lab run sh -c 'kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Auto Color Theme Selection" --type bool false; kwriteconfig6 --file kwriterc --group "KTextEditor Renderer" --key "Color Theme" "Veil Glass"'
lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Veil; cp frames.py $H/Documents/
place() { echo "for (const w of workspace.windowList()) if (String(w.resourceClass).includes('$1')) w.frameGeometry = {x: $2, y: $3, width: $4, height: $5};" > $L/p.js; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/p.js p$RANDOM > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; sleep .6; }
lab open plasma-discover; sleep 4; place discover 980 20 920 560; lab input at 1510 325 wait 100 click wait 600 at 1060 450 wait 200 click wait 1500 > /dev/null; lab shot $S/dol-0.png > /dev/null    # Discover: a category
lab open dolphin $H; sleep 2.5; place dolphin 20 20 940 980; lab input at 500 250 wait 100 click wait 200 key 87 wait 500 key 61 wait 500 key 62 wait 1500 > /dev/null    # information, split, terminal
lab shot $S/dol-2.png > /dev/null; lab input at 300 600 wait 100 click wait 700 > /dev/null; lab open kwrite $H/Documents/frames.py; sleep 1.5; place kwrite 980 600 920 410; lab shot $S/dol-1.png > /dev/null; lab stop
