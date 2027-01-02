#!/bin/bash
# System Settings opened straight on a page and left alone, then minimized and brought back.  open-lab.sh NAME PAGE max|WIDTH
S=/tmp/veil-style; NAME=$1; cd ~/veil-theme; export LAB=$NAME; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-$NAME
lab start || exit 1; echo "export QT_PLUGIN_PATH=$S/veil-build/plugins VEIL_DEBUG=1" >> $L/env; lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Veil
# remember the size the way the app does
js() { echo "$1" > $L/j.js; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/j.js j$RANDOM > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; }
[ -z "$WALL" ] || lab run qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "desktops().forEach(function(d){ d.wallpaperPlugin = 'org.kde.color'; d.currentConfigGroup = ['Wallpaper','org.kde.color','General']; d.writeConfig('Color', '$WALL'); });" > /dev/null
lab open systemsettings; sleep 2.5
if [ "$3" = max ]; then js 'for (const w of workspace.windowList()) if (w.normalWindow) w.setMaximize(true, true);'; else js "for (const w of workspace.windowList()) if (w.normalWindow) w.frameGeometry = {x: 60, y: 60, width: $3, height: 800};"; fi
sleep 1; js 'for (const w of workspace.windowList()) if (w.normalWindow) w.closeWindow();'; sleep 1.2
lab open systemsettings $2; for t in 1 2 3; do sleep 1.4; lab shot $S/$NAME-$t.png > /dev/null; done
js 'for (const w of workspace.windowList()) if (w.normalWindow) w.minimized = true;'; sleep 1; js 'for (const w of workspace.windowList()) if (w.normalWindow) { w.minimized = false; workspace.activeWindow = w; }'; sleep 1.8; lab shot $S/$NAME-4.png > /dev/null
cp $L/systemsettings.log $S/logs/$NAME.log; lab stop
