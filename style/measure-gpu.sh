#!/bin/bash
# GPU time of KWin with the windows of LAYOUT in front of a moving picture.  bench.sh LAYOUT VARIANT...
S=/tmp/veil-style; LAYOUT=$1; shift; cd ~/veil-theme; export LAB=bench; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-bench
PATH=$S/bin:$PATH lab start || exit 1; H=$(lab run printenv HOME); cp frames.py $H/Documents/; lab run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Veil
K=$(for p in $(grep -lszx "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR" /proc/[0-9]*/environ 2>/dev/null | cut -d/ -f3); do :; done; pgrep -f "kwin_wayland --virtual.*veil-lab-bench" | while read p; do [ "$(cat /proc/$p/comm)" = kwin_wayland ] && echo $p; done | head -1)
gpu() { cat /proc/$K/fdinfo/* 2>/dev/null | awk '/^drm-client-id/{id=$2} /^drm-engine-(gfx|compute)/{if(!((id,$1) in seen)){seen[id,$1]=1; t+=$2}} END{printf "%.0f", t}'; }
js() { echo "$1" > $L/j.js; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript $L/j.js j$RANDOM > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; }
lab open qml-qt6 $S/moving.qml; sleep 1; js 'for (const w of workspace.windowList()) if (w.caption == "moving") w.keepBelow = true;'
declare -A ENVV=([solid]="QT_STYLE_OVERRIDE=Breeze" [all]="VEIL_BLUR_ALL=1" [bars]="VEIL_X=1" [none]="")
for v in "$@"; do
    if [ $v != none ]; then
        E="env QT_PLUGIN_PATH=$S/veil-build/plugins ${ENVV[$v]}"
        case $LAYOUT in
            four) lab open $E dolphin $H; lab open $E systemsettings; lab open $E plasma-discover; lab open $E kwrite $H/Documents/frames.py; sleep 4.5
                P='{"dolphin":[0,0,960,540],"systemsettings":[960,0,960,540],"discover":[0,540,960,540],"kwrite":[960,540,960,540]}' ;;
            *) lab open $E $LAYOUT; sleep 3; P="{\"$LAYOUT\":[0,0,1920,1080]}" ;;
        esac
        js "const s=$P; for (const w of workspace.windowList()) for (const k in s) if (String(w.resourceClass).includes(k)) w.frameGeometry={x:s[k][0],y:s[k][1],width:s[k][2],height:s[k][3]};"
    fi; sleep 1.2
    a=$(gpu); ta=$(date +%s%N); sleep 4; b=$(gpu); tb=$(date +%s%N); fps=$(grep FPS $L/qml-qt6.log | tail -3 | head -1 | grep -o '[0-9]*$')
    awk -v v=$v -v l=$LAYOUT -v a=$a -v b=$b -v ta=$ta -v tb=$tb -v f="$fps" 'BEGIN{printf "%-8s %-6s GPU %5.2f %% of the time, %6.3f ms a frame at %s fps\n", l, v, (b-a)/(tb-ta)*100, (b-a)/1e6/((tb-ta)/1e9)/(f?f:60), f}'
    [ -n "$SHOT" ] && lab shot $S/bench-$v.png > /dev/null
    js 'for (const w of workspace.windowList()) if (w.normalWindow && w.caption != "moving") w.closeWindow();'; sleep .8
done; lab stop
