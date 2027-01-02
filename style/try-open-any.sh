#!/bin/bash
# System Settings opened straight on a page and left alone, then minimized and brought back.  open-lab.sh NAME PAGE max|WIDTH
S=/tmp/veil-style; NAME=$1; cd ~/veil-theme; export LAB=$NAME; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-$NAME
lab start || exit 1; echo "export QT_PLUGIN_PATH=$S/veil-build/plugins VEIL_DEBUG=1" >> $L/env; lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Veil
js() { echo "$1" > $L/j.js; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/j.js j$RANDOM > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; }
H=$(lab run printenv HOME); cp frames.py $H/Documents/
for app in "kinfocenter" "plasma-discover" "dolphin $H" "plasma-systemmonitor" "kwrite $H/Documents/frames.py"; do n=${app%% *}
    lab open $app; sleep 2; js 'for (const w of workspace.windowList()) if (w.normalWindow) w.setMaximize(true, true);'; sleep .8; js 'for (const w of workspace.windowList()) if (w.normalWindow) w.closeWindow();'; sleep .8
    lab open $app; sleep 2.6; lab shot $S/any-$n-1.png > /dev/null; js 'for (const w of workspace.windowList()) if (w.normalWindow) w.minimized = true;'; sleep .5; js 'for (const w of workspace.windowList()) if (w.normalWindow) { w.minimized = false; workspace.activeWindow = w; }'; sleep 1.2; lab shot $S/any-$n-2.png > /dev/null
    js 'for (const w of workspace.windowList()) if (w.normalWindow) w.closeWindow();'; sleep .6
done; lab stop
