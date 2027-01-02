#!/bin/bash
# The icon of an app that takes long to start, with the mouse still on it.  start-lab.sh NAME
S=/tmp/veil-style; mkdir -p $S; NAME=$1; cd ~/veil-theme; export LAB=$NAME; lab() { test/lab.sh "$@"; }; L=$XDG_RUNTIME_DIR/veil-lab-$NAME
lab start || exit 1; mkdir -p $L/data/applications
if [ -n "$WIDGET" ]; then rm -rf $L/data/plasma/plasmoids/wirekurosastak.dock/contents/ui; cp -a $WIDGET/contents/ui $L/data/plasma/plasmoids/wirekurosastak.dock/contents/ui; fi
printf '#!/bin/bash\nsleep 4\nexec dolphin "$@"\n' > $L/home/slow; chmod +x $L/home/slow
grep -v -E '^(DBusActivatable|TryExec)' /usr/share/applications/org.kde.dolphin.desktop | sed "0,/^Exec=.*/s||Exec=$L/home/slow %u\nStartupNotify=true|" > $L/data/applications/org.kde.dolphin.desktop
lab run kbuildsycoca6 > /dev/null 2>&1; lab run kquitapp6 plasmashell > /dev/null 2>&1; sleep .6; lab open plasmashell --no-respawn; sleep 3.5
X=914; lab input at 600 500 wait 200 move $X 1046 wait 1200 click wait 7600 move 600 500 wait 2500 > /dev/null &
sleep 1.5; lab shot $S/$NAME-0.png > /dev/null; sleep .5
for k in 1 2 3 4; do sleep .5; lab shot $S/$NAME-$k.png > /dev/null; done; sleep 3.4; lab shot $S/$NAME-5.png > /dev/null; sleep 2.8; lab shot $S/$NAME-6.png > /dev/null; wait
tail -3 $L/plasmashell.log
grep -i -E 'wirekurosastak.*(Error|undefined)' $L/plasmashell.log | sort | uniq -c | head; lab stop
