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
#   style-on    the app style of Veil, Breeze with glass: apps use it from the next login. An app style of your own is kept
#   style-off   takes that back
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

style_file=$HOME/.local/lib/veil/plugins/styles/veil.so
style_env=$smooth_folder/veil-style.sh

setting() {     # FILE GROUP KEY [VALUE]: reads it, or writes it. An empty value deletes it
    if [ $# = 3 ]; then
        kreadconfig6 --file "$1" --group "$2" --key "$3"
    elif [ -n "$4" ]; then
        kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"
    else
        kwriteconfig6 --file "$1" --group "$2" --key "$3" --delete ''
    fi
}

# KWrite and Kate paint the ground of the text themselves. Veil Glass is the see-through one of the two editor themes.
editors() {
    for rc in kwriterc katerc; do
        theme=$(setting $rc 'KTextEditor Renderer' 'Color Theme')
        automatic=$(setting $rc 'KTextEditor Renderer' 'Auto Color Theme Selection')
        case $1:$theme:$automatic in
            on:*:false) ;;      # it is set already, or you chose a theme yourself
            on:*)
                setting $rc 'KTextEditor Renderer' 'Color Theme' 'Veil Glass'
                setting $rc 'KTextEditor Renderer' 'Auto Color Theme Selection' false ;;
            off:'Veil Glass':*)
                setting $rc 'KTextEditor Renderer' 'Color Theme' ''
                setting $rc 'KTextEditor Renderer' 'Auto Color Theme Selection' '' ;;
        esac
    done
}

# Compiled code: it needs the same kind of processor, and a Qt that is not older. Without that, all stays as it is.
runs_here() {
    case $(LC_ALL=C ldd "$1" 2>&1) in *'not found'*|*'not a dynamic'*|'') return 1 ;; esac
}

style_on() {
    scheme=$(setting kdeglobals General ColorScheme)
    if [ ! -e "$style_file" ]; then
        case $scheme in Veil*) ;; *) return ;; esac
        case $(setting kdeglobals KDE widgetStyle) in ''|[Bb]reeze|Veil) ;; *) return ;; esac
        runs_here "$PWD/veil.so" || return
        first=yes
    fi
    if ! cmp -s veil.so "$style_file" && runs_here "$PWD/veil.so"; then
        # never write into the old file: programs that are running use it
        mkdir -p "${style_file%/*}" && cp veil.so "$style_file.$$" && mv -f "$style_file.$$" "$style_file" || return
    fi
    if [ ! -e "$style_env" ]; then
        mkdir -p "$smooth_folder" && cat > "$style_env" <<'END'
# Written by the Dock Hover Effect widget, see its settings. This is where Qt finds the app style of Veil.
export QT_PLUGIN_PATH="$HOME/.local/lib/veil/plugins${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
END
    fi
    if [ "$first" = yes ]; then
        setting kdeglobals KDE widgetStyle Veil
        [ -n "$(setting breezerc Style MenuOpacity)" ] || setting breezerc Style MenuOpacity 60
    fi
    # only once the style is there, which takes a login
    case $QT_PLUGIN_PATH:$(setting kdeglobals KDE widgetStyle):$scheme in
        *lib/veil/plugins*:Veil:Veil) add veil-glass.theme org.kde.syntax-highlighting/themes; editors on ;;
        *) editors off ;;
    esac
}

style_off() {
    [ -e "$style_file" ] || return
    [ "$(setting kdeglobals KDE widgetStyle)" = Veil ] && setting kdeglobals KDE widgetStyle Breeze
    [ "$(setting breezerc Style MenuOpacity)" = 60 ] && setting breezerc Style MenuOpacity ''
    editors off
    rm -f "$style_file" "$style_env"
    rmdir -p --ignore-fail-on-non-empty "${style_file%/*}" 2> /dev/null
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
    style-on) style_on ;;
    style-off) style_off ;;
esac
exit 0
