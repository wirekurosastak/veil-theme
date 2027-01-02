#!/bin/bash
# The app style the way a user gets it: Veil from release/, then a new login, then apps. Pictures go to the folder given.   test/glass.sh FOLDER
OUT=$(realpath -m "${1:?folder for the pictures}"); mkdir -p "$OUT"; cd "$(dirname "$0")/.." || exit 1
export LAB=glass; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-$LAB
get() { lab run kreadconfig6 --file "$1" --group "$2" --key "$3"; }
say() { echo "$1: style $(get kdeglobals KDE widgetStyle), KWrite '$(get kwriterc 'KTextEditor Renderer' 'Color Theme')', file $([ -e "$L/home/.local/lib/veil/plugins/styles/veil.so" ] && echo there || echo missing)"; }
members() { grep -lszx "XDG_RUNTIME_DIR=$L/run" /proc/[0-9]*/environ 2> /dev/null | cut -d/ -f3; }       # programs of this lab, and no others
users() { for p in $(members); do grep -q "$L/home/.local/lib/veil/plugins/styles/veil.so" "/proc/$p/maps" 2> /dev/null && cat "/proc/$p/comm"; done | sort | tr '\n' ' '; }
shell() { lab run kquitapp6 plasmashell > /dev/null 2>&1; sleep .8; lab open plasmashell --no-respawn; sleep 4; }
apps() {
    lab open dolphin "$L/home"; lab open kwrite "$L/home/Documents/frames.py"; lab open kcalc; lab open systemsettings; sleep 5
    echo 'const spots = {"dolphin": [40, 30, 900, 480], "kwrite": [980, 30, 900, 480], "systemsettings": [40, 530, 900, 480], "kcalc": [980, 530, 420, 480]};
for (const w of workspace.windowList()) for (const k in spots) if (String(w.resourceClass).includes(k)) w.frameGeometry = {x: spots[k][0], y: spots[k][1], width: spots[k][2], height: spots[k][3]};' > "$L/place.js"
    lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$L/place.js" "$1" > /dev/null; lab run qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start > /dev/null; sleep 1.5
    lab shot "$OUT/$1.png" > /dev/null; echo "  uses it: $(users)"
    for p in $(members); do case $(cat "/proc/$p/comm" 2> /dev/null) in dolphin|kwrite|kcalc|systemsettings) kill "$p" ;; esac; done; sleep 1
}
lab start || exit 1; sleep 3; cp frames.py "$L/home/Documents/"
say 'installed'; apps 1-before-login
echo "[ ! -e '$L/config/plasma-workspace/env/veil-style.sh' ] || . '$L/config/plasma-workspace/env/veil-style.sh'" >> "$L/env"; shell      # startplasma reads these files at the login
say 'after the login'; apps 2-after-login
lab run plasma-apply-lookandfeel -a org.kde.breeze.desktop > /dev/null 2>&1; sleep 3; say 'Breeze theme'
lab run plasma-apply-lookandfeel -a veil > /dev/null 2>&1; sleep 3; say 'back to Veil'
box() { lab run qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "panels().forEach(p => p.widgets('wirekurosastak.dock').forEach(w => { w.currentConfigGroup = ['General']; w.writeConfig('glassApps', $1); w.reloadConfig(); }))"; sleep 2; }
box false; say 'box off'; box true; say 'box on'
grep -iE 'wirekurosastak.*(Error|undefined)' "$L"/{shell,plasmashell}.log | sort | uniq -c
lab stop
