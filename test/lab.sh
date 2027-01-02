#!/bin/bash
# An isolated Plasma session with an empty profile, for testing. Your own session, files, sound and system services are not touched.
#
#   test/lab.sh start [WIDTH HEIGHT SCALE]   starts it, installs release/ the way a user would, applies the theme
#   test/lab.sh run COMMAND...               runs a command inside, 20 seconds at most
#   test/lab.sh open COMMAND...              starts a program inside
#   test/lab.sh input ACTION...              mouse and keys: at X Y, move X Y, click, right, key CODE, wait MS ...
#   test/lab.sh shot FILE [WxH+X+Y]          screenshot
#   test/lab.sh stop
#
# LAB=name keeps several apart. Needs: kwin_wayland, gcc, wayland-scanner, plasma-wayland-protocols, python3-dbus, python3-pillow.
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=${HERE%/*}
L=${XDG_RUNTIME_DIR:-/tmp}/veil-lab-${LAB:-main}
SHELL_BUS="qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell"

inside() { ( . "$L/env"; cd "$L/home" && exec "$@" ); }

start() {
    stop; mkdir -p "$L"/{home/{Desktop,Documents,Downloads,Music,Pictures,Videos},config/{kdedefaults,wireplumber},cache,state,run,data/{icons,wallpapers,color-schemes}}; chmod 700 "$L/run"
    local protocol=/usr/share/plasma-wayland-protocols/fake-input.xml
    wayland-scanner client-header $protocol "$L/fake-input.h" && wayland-scanner private-code $protocol "$L/fake-input.c" &&
        gcc -I"$L" -o "$L/input" "$HERE/input.c" "$L/fake-input.c" $(pkg-config --cflags --libs wayland-client) || return 1
    cat > "$L/env" <<ENV
unset DISPLAY XAUTHORITY WAYLAND_DISPLAY SESSION_MANAGER XDG_ACTIVATION_TOKEN QT_PLUGIN_PATH
export HOME=$L/home XDG_DATA_HOME=$L/data XDG_CONFIG_HOME=$L/config XDG_CACHE_HOME=$L/cache XDG_STATE_HOME=$L/state XDG_RUNTIME_DIR=$L/run
export XDG_CONFIG_DIRS=$L/config/kdedefaults:/etc/xdg XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland XDG_MENU_PREFIX=plasma-
export QT_QPA_PLATFORM=wayland QT_FORCE_STDERR_LOGGING=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 LANGUAGE=en_US PIPEWIRE_RUNTIME_DIR=$L/run PULSE_SERVER=unix:$L/run/pulse/native
export DBUS_SYSTEM_BUS_ADDRESS=unix:path=$L/run/system-bus SOLID_FAKEHW=$L/devices.xml
ENV
    # no drives, so none of your disk or network share names end up in a picture
    echo '<machine><device udi="/org/kde/solid/fakehw/computer"><property key="name">Computer</property><property key="vendor">Veil</property></device></machine>' > "$L/devices.xml"
    # packages, installed the way System Settings does it
    ( . "$L/env"; cd "$ROOT/release" || exit 1
      # the parts come from release/ and not from the store, so the global theme must not ask for them
      mkdir "$L/global" && tar xzf veil-global-theme.tar.gz -C "$L/global" && python3 -c 'import json, sys; p = sys.argv[1]; d = json.load(open(p)); d.pop("X-KPackage-Dependencies", None); json.dump(d, open(p, "w"))' "$L/global/veil/metadata.json" || exit 1
      kpackagetool6 -t Plasma/LookAndFeel -i "$L/global/veil" && kpackagetool6 -t Plasma/Theme -i veil-plasma-style.tar.gz && kpackagetool6 -t Plasma/Applet -i wirekurosastak.dock.plasmoid || exit 1
      tar xzf veil-icons.tar.gz -C "$L/data/icons" && tar xzf veil-wallpaper.tar.gz -C "$L/data/wallpapers" && cp Veil.colors "$L/data/color-schemes/" || exit 1
    ) > "$L/install.log" 2>&1 || { cat "$L/install.log"; return 1; }
    # there is no network in here: keep its error icon behind the arrow
    sed -i 's/"org.kde.kdeconnect"\]/"org.kde.kdeconnect", "org.kde.plasma.networkmanagement"]/' "$L/data/plasma/look-and-feel/veil/contents/layouts/org.kde.plasma.desktop-layout.js"
    printf '[General]\nLastSeenVersion=99.0.0\n' > "$L/config/plasma-welcomerc"
    printf '[General]\nXftAntialias=true\nXftSubPixel=none\n' > "$L/config/kdeglobals"
    cat > "$L/session.sh" <<SESSION
unset DISPLAY
echo "export WAYLAND_DISPLAY=\$WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS='\$DBUS_SESSION_BUS_ADDRESS'" >> $L/env
dbus-update-activation-environment --all 2>/dev/null
pipewire & sleep .2; wireplumber -p policy & pipewire-pulse &      # sound without any real sound card
plasma-apply-lookandfeel -a veil
( for i in 1 2 3 4 5 6 7 8 9 10; do sleep .3; pactl load-module module-null-sink sink_name=speakers sink_properties=device.description=Speakers && pactl set-sink-volume speakers 62% && break; done ) &
plasmashell --no-respawn > $L/shell.log 2>&1 &
touch $L/up; exec sleep 100000
SESSION
    # a system bus of its own: no real service can be reached or started from here
    cat > "$L/system-bus.conf" <<BUS
<busconfig><listen>unix:path=$L/run/system-bus</listen><auth>EXTERNAL</auth>
<policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy></busconfig>
BUS
    ( . "$L/env"; setsid dbus-daemon --config-file="$L/system-bus.conf" --nofork --nopidfile & sleep .15; exec setsid python3 "$HERE/system-bus.py" ) > "$L/system-bus.log" 2>&1 < /dev/null &
    ( . "$L/env"; cd "$L/home"; exec setsid dbus-run-session -- kwin_wayland --virtual --width "${1:-1920}" --height "${2:-1080}" --scale "${3:-1}" --no-lockscreen --socket veil-lab --exit-with-session "bash $L/session.sh" ) > "$L/kwin.log" 2>&1 < /dev/null &
    for i in $(seq 50); do [ -e "$L/up" ] && break; sleep .1; done
    [ -e "$L/up" ] || { tail -5 "$L/kwin.log"; return 1; }
    inside timeout 30 python3 "$HERE/grab.py" --panel && sleep .5
}

# processes of this lab, and no others: they carry its private folder in their environment
members() { grep -lszx "XDG_RUNTIME_DIR=$L/run" /proc/[0-9]*/environ 2> /dev/null | cut -d/ -f3; }

stop() {
    [ -d "$L" ] || return 0
    kill $(members) 2> /dev/null
    for i in $(seq 25); do [ -z "$(members)" ] && break; [ "$i" = 12 ] && kill -9 $(members) 2> /dev/null; sleep .1; done
    mountpoint -q "$L/run/doc" && fusermount3 -uz "$L/run/doc"      # the document portal, never delete through it
    rm -rf --one-file-system "$L"
}

# without a running lab these would reach your own desktop
case $1 in run|open|input|shot) [ -e "$L/up" ] || { echo "the lab is not running" >&2; exit 1; } ;; esac

case $1 in
    start) shift; start "$@" ;;
    stop) stop ;;
    run) shift; ( . "$L/env"; cd "$L/home" && exec timeout -k 2 20 "$@" ) ;;
    open) shift; ( . "$L/env"; cd "$L/home" && exec setsid "$@" ) > "$L/$(basename "$1").log" 2>&1 < /dev/null & ;;
    input) shift; inside "$L/input" "$@" ;;
    shot) shift; FILE=$(realpath -m "$1"); shift; ( . "$L/env"; exec timeout 9 python3 "$HERE/grab.py" "$FILE" "$@" ) ;;
    *) sed -n '2,12p' "$0" ;;
esac
