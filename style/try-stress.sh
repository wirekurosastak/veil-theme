#!/bin/bash
S=/tmp/veil-style; cd ~/veil-theme; export LAB=stress; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-stress
lab start || exit 1; H=$(lab run printenv HOME); mkdir -p $H/.local/lib/veil/plugins/styles; cp $S/veil-build/plugins/styles/veil.so $H/.local/lib/veil/plugins/styles/
printf 'export QT_PLUGIN_PATH="$HOME/.local/lib/veil/plugins${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"\n' > $S/veil-style.sh; cat $S/veil-style.sh >> $L/env
lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Veil
js() { echo "$1" > $L/j.js; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/j.js j$RANDOM > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; }
alive() { for p in $(grep -lszx "XDG_RUNTIME_DIR=$L/run" /proc/[0-9]*/environ 2>/dev/null | cut -d/ -f3); do cat /proc/$p/comm; done | grep -c -E '^(dolphin|systemsettings|plasma-discover|kwrite|kcalc)$'; }
T=$(date '+%F %T')
for round in 1 2 3; do
    lab open dolphin; lab open systemsettings; lab open plasma-discover; lab open kwrite; lab open kcalc; sleep 3.5; echo "round $round: open $(alive) of 5"
    for w in 420 1100 700 1500 500 900; do js "for (const w of workspace.windowList()) if (w.normalWindow) w.frameGeometry = {x: 100, y: 60, width: $w, height: $((w*2/3+150))};"; done
    js 'for (const w of workspace.windowList()) if (w.normalWindow) w.setMaximize(true, true);'; sleep .3; js 'for (const w of workspace.windowList()) if (w.normalWindow) w.setMaximize(false, false);'; sleep .3
    lab run plasma-apply-colorscheme $([ $round = 2 ] && echo Veil || echo BreezeLight) > /dev/null; sleep .8; echo "round $round: after resizing and new colors $(alive) of 5"
    [ $round = 1 ] && { js 'const s={"dolphin":[20,20,900,560],"systemsettings":[940,20,900,560],"discover":[20,600,900,420],"kcalc":[940,600,400,400],"kwrite":[1360,600,500,400]}; for (const w of workspace.windowList()) for (const k in s) if (String(w.resourceClass).includes(k)) w.frameGeometry={x:s[k][0],y:s[k][1],width:s[k][2],height:s[k][3]};'; sleep 1; lab shot $S/light.png > /dev/null; }
    [ $round = 1 ] && { lab run plasma-apply-colorscheme Veil > /dev/null; sleep 1; lab shot $S/light-back.png > /dev/null; }
    js 'for (const w of workspace.windowList()) if (w.normalWindow) w.closeWindow();'; sleep 1.2; echo "round $round: closed, still running $(alive)"
done
echo "crashes: $(coredumpctl list --since "$T" --no-legend 2>/dev/null | wc -l)"; lab stop
