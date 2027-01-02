#!/bin/bash
# The mouse over side bars and lists.  hover-lab.sh NAME STYLE WALLPAPER(veil|#color)
S=/tmp/veil-style; NAME=$1; cd ~/veil-theme; export LAB=$NAME; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-$NAME
lab start || exit 1; H=$(lab run printenv HOME); echo "export QT_PLUGIN_PATH=$S/veil-build/plugins" >> $L/env; lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle $2; (cd $H && touch Documents/{a,b,c,d}.txt; cp ~/veil-theme/frames.py Documents/; zip -q p.zip Documents/*)
[ "$3" = veil ] || lab run qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "desktops().forEach(function(d){ d.wallpaperPlugin = 'org.kde.color'; d.currentConfigGroup = ['Wallpaper','org.kde.color','General']; d.writeConfig('Color', '$3'); });" > /dev/null
lab open dolphin $H; lab open systemsettings; lab open plasma-discover; lab open ark $H/p.zip; sleep 5
echo 'const s={"dolphin":[20,20,900,500],"systemsettings":[940,20,900,500],"discover":[20,540,900,480],"ark":[940,540,900,480]}; for (const w of workspace.windowList()) for (const k in s) if (String(w.resourceClass).includes(k)) w.frameGeometry={x:s[k][0],y:s[k][1],width:s[k][2],height:s[k][3]};' > $L/p.js
lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/p.js p > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; sleep 1
lab input at 600 805 click wait 300 at 748 831 click wait 500 > /dev/null     # Discover's message
n=0; for p in "80 229" "400 160" "1000 257" "100 710" "1000 700"; do n=$((n+1)); lab input at ${p/ / } wait 100 move $((${p% *}+3)) $((${p#* }+1)) wait 900 > /dev/null; lab shot $S/$NAME-$n.png > /dev/null; done
lab input at 600 420 click wait 200 > /dev/null; lab input at 80 229 wait 600 > /dev/null; lab shot $S/$NAME-6.png > /dev/null # details
lab run qdbus-qt6 $(lab run qdbus-qt6 2>/dev/null | grep -m1 org.kde.dolphin) /dolphin/Dolphin_1 org.kde.KMainWindow.activateAction details > /dev/null 2>&1; sleep .8; lab input at 420 190 wait 700 > /dev/null; lab shot $S/$NAME-7.png > /dev/null
lab stop
