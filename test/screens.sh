#!/bin/bash
# Takes the pictures for the KDE Store (store/pictures/) and for the global theme (previews/) in isolated sessions.
# Run package.py first, and again afterwards: the previews go into the global theme. Takes about half a minute.
cd "$(dirname "$0")/.." || exit 1
OUT=$PWD/store/pictures; mkdir -p "$OUT" previews
BUS="qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell"

lab() { local name=$1; shift; LAB=$name test/lab.sh "$@"; }
shot() { lab "$1" shot "$OUT/$2.png" > /dev/null; }
menu() { lab "$1" run $BUS.activateLauncherMenu > /dev/null; }
script() { lab "$1" run $BUS.evaluateScript "$2"; }
desktop() {     # the menu, the calendar, volume and notifications over the plain desktop
    lab desk start || return
    lab desk input at 960 300; menu desk; sleep 1.2; shot desk 1-menu
    lab desk input key 1 wait 350 move 1120 1050 click wait 1100; shot desk calendar; lab desk input key 1 wait 400
    lab desk run pactl set-sink-volume speakers 62%
    sleep 2.5; lab desk input move 1025 1050 click wait 900 move 960 420 wait 600; shot desk volume; lab desk input key 1 wait 400 move 960 300
    lab desk open timeout 12 notify-send -a Discover -i plasmadiscover -A a=Install -A b=Later "Updates available" "4 updates are ready to install."
    lab desk open timeout 12 notify-send -a Dolphin -i org.kde.dolphin "Copying finished" "12 files were copied to Documents."; sleep 1.6; shot desk notifications
    lab desk stop
}

apps() {        # Dolphin, KWrite and Konsole side by side
    lab apps start || return
    local home; home=$(lab apps run printenv HOME)
    for f in Documents/{Budget.ods,Letter.odt,Notes.md,Report.pdf,Slides.odp} Pictures/{Lake.jpg,Forest.jpg} Music/Song.flac Downloads/archive.zip; do echo > "$home/$f"; done
    cp frames.py "$home/Documents/"
    cat > "$home/.bashrc" <<'RC'
PS1='\[\e[1;34m\]~\[\e[0m\] $ '; clear
echo -e "\e[1;34m~\e[0m $ ls --color Documents"; ls --color=always -p ~/Documents ~ | grep -v ':$'
echo; for b in 3 9; do for c in 0 1 2 3 4 5 6 7; do echo -en "\e[${b}${c}m██████\e[0m "; done; echo; done; echo
RC
    lab apps open dolphin "$home"; sleep 1.6
    lab apps open konsole; sleep 1.2
    lab apps open dolphin "$home/Documents"; lab apps open kwrite "$home/Documents/Notes.md"; sleep .8; lab apps open kwrite "$home/Documents/Slides.odp"; sleep .8     # behind the others, for the numbers on the icons
    lab apps open kwrite "$home/Documents/frames.py"; sleep 2.2
    # place the windows
    cat > "$home/../place.js" <<'JS'
const spots = {"dolphin": [90, 90, 900, 590], "konsole": [90, 700, 900, 280], "kwrite": [1020, 90, 810, 890]};
for (const w of workspace.windowList()) for (const k in spots) if (String(w.resourceClass).includes(k)) w.frameGeometry = {x: spots[k][0], y: spots[k][1], width: spots[k][2], height: spots[k][3]};
JS
    lab apps run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$home/../place.js" place > /dev/null; lab apps run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; sleep .8
    lab apps input at 500 860 click wait 100; lab apps run true; sleep .3; shot apps 2-apps
    lab apps stop
}

widgets() {     # desktop widgets
    lab wid start || return
    script wid 'var d = desktops()[0]; d.addWidget("org.kde.plasma.analogclock", 130, 130, 300, 300); d.addWidget("org.kde.plasma.calendar", 480, 130, 440, 440); d.addWidget("org.kde.plasma.calculator", 970, 130, 300, 440); d.addWidget("org.kde.plasma.digitalclock", 1330, 130, 420, 220);' > /dev/null
    lab wid input at 960 780; sleep 2.5; shot wid 3-widgets
    lab wid stop
}

lockscreen() {
    lab lock start || return
    lab lock open timeout 7 /usr/libexec/kscreenlocker_greet --testing; sleep 2.2; lab lock input move 900 500 wait 900; shot lock 4-lockscreen
    lab lock stop
}

bright() {      # the readability test: a white page right behind the glass
    lab white start || return
    lab white open qml-qt6 "$PWD/test/white.qml"; sleep 1.4; menu white; sleep 1.2; shot white white-menu
    lab white stop
}

for part in ${*:-desktop apps widgets lockscreen bright}; do $part & done; wait
if [ -e "$OUT/1-menu.png" ]; then
    magick "$OUT/1-menu.png" -quality 92 previews/fullscreenpreview.jpg & magick "$OUT/1-menu.png" -resize 600x337! previews/preview.png & { [ -e "$OUT/4-lockscreen.png" ] && magick "$OUT/4-lockscreen.png" -resize 600x337! previews/lockscreen.png; } & wait
fi
ls "$OUT"
