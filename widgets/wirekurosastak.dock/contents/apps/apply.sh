#!/bin/sh
# SPDX-FileCopyrightText: 2026 wirekurosastak
# SPDX-License-Identifier: GPL-2.0-or-later
#
#   colors      gives Konsole, KWrite and Kate the colors of Veil, if its color scheme is in use. Files that are already there are kept
#   follow      the theme has changed: Konsole takes the profile that belongs to it. A profile of your own is left alone
#   wheel-first the same as wheel-on, unless the wheel already does something else
#   wheel-on    the mouse wheel on a title bar changes the transparency of the window
#   wheel-off   takes that back
#   notices-first PLACE  the same as notices-on, unless you chose a place yourself
#   notices-on PLACE     notifications appear in the middle of the screen: PLACE is BottomCenter or TopCenter
#   notices-move PLACE   the panel moved to another edge: they follow, if they are in the middle
#   notices-off takes that back: they appear at the end of the panel
#   lock-on     the lock screen shows the wallpaper of the Veil theme in use. A picture of your own is kept
#   lock-off    takes that back
#   smooth-on   from the next login, animations use the refresh rate of the monitor they are on. Qt uses the one of the first monitor
#   smooth-off  takes that back
cd "$(dirname "$0")" || exit 1
data=${XDG_DATA_HOME:-$HOME/.local/share}

add() {
    [ -e "$data/$2/$1" ] && return 1
    mkdir -p "$data/$2" && cp "$1" "$data/$2/"
}

konsole_default() {
    kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile
}

# Each Veil color scheme has a Konsole profile with the same name. Without one, Konsole goes back to its own default.
follow() {
    wanted=$(kreadconfig6 --file kdeglobals --group General --key ColorScheme).profile
    case $wanted in Veil*) [ -e "$data/konsole/$wanted" ] || return ;; *) wanted= ;; esac
    case $(konsole_default) in
        "$wanted") return ;;
        Veil*.profile) ;;
        '') [ "$1" = changed ] || return ;;
        *) return ;;
    esac
    if [ -n "$wanted" ]; then
        kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile "$wanted"
    elif [ "$1" = changed ]; then
        kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile --delete ''
    fi
}

colors() {
    case $(kreadconfig6 --file kdeglobals --group General --key ColorScheme) in Veil*) ;; *) return ;; esac

    # KWrite and Kate pick this one by themselves, because its background is the same as in the color scheme
    add veil.theme org.kde.syntax-highlighting/themes

    # Konsole needs a profile. Make it the default only once, and only if no other was chosen.
    add Veil.colorscheme konsole
    if add Veil.profile konsole && [ -z "$(konsole_default)" ]; then
        kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile Veil.profile
    fi
}

wheel_action() {
    kreadconfig6 --file kwinrc --group MouseBindings --key CommandTitlebarWheel
}

wheel() {
    kwriteconfig6 --file kwinrc --group MouseBindings --key CommandTitlebarWheel "$@"
    dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure
}

notices() {
    now=$(kreadconfig6 --file plasmanotifyrc --group Notifications --key PopupPosition)
    case $1:$now in
        on:*|first:|move:TopCenter|move:BottomCenter) set -- "$2" ;;
        off:TopCenter|off:BottomCenter) set -- --delete '' ;;
        *) return ;;
    esac
    kwriteconfig6 --notify --file plasmanotifyrc --group Notifications --key PopupPosition "$@"
}

# The global theme cannot set this, and distributions such as Fedora put their own picture there.
lock() {
    file=${XDG_CONFIG_HOME:-$HOME/.config}/kscreenlockerrc
    now=$(sed -n '/^\[Greeter\]\[Wallpaper\]\[org.kde.image\]\[General\]$/,/^\[/s/^Image=//p' "$file" 2> /dev/null)
    case $now in ''|*/wallpapers/veil|*/wallpapers/veil/|*/wallpapers/veil-*) ;; *) return ;; esac
    theme=$(kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage)
    case $1$theme in onveil*) [ -d "$data/wallpapers/$theme" ] && set -- "$data/wallpapers/$theme/" ;; *) set -- --delete '' ;; esac
    [ "$1" = on ] && return
    for key in Image PreviewImage; do
        kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key $key "$@"
    done
}

smooth_folder=${XDG_CONFIG_HOME:-$HOME/.config}/plasma-workspace/env
smooth_file=$smooth_folder/veil-smooth-animations.sh

smooth() {
    grep -qs QSG_USE_SIMPLE_ANIMATION_DRIVER "$smooth_folder"/*.sh && return      # you have it already
    mkdir -p "$smooth_folder" && cat > "$smooth_file" <<'END'
# Written by the Dock Hover Effect widget, see its settings. Every monitor times animations by its own refresh rate, not by the first one's.
export QSG_USE_SIMPLE_ANIMATION_DRIVER=1
END
}

case $1 in
    colors) colors; follow ;;
    follow) colors; follow changed ;;
    wheel-first) [ -z "$(wheel_action)" ] && wheel 'Change Opacity' ;;
    wheel-on) wheel 'Change Opacity' ;;
    wheel-off) [ "$(wheel_action)" = 'Change Opacity' ] && wheel --delete '' ;;
    notices-*) notices "${1#notices-}" "$2" ;;
    lock-on) lock on ;;
    lock-off) lock off ;;
    smooth-on) smooth ;;
    smooth-off) rm -f "$smooth_file" ;;
esac
exit 0
