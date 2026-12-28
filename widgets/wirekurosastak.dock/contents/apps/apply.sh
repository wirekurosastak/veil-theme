#!/bin/sh
# SPDX-FileCopyrightText: 2026 wirekurosastak
# SPDX-License-Identifier: GPL-2.0-or-later
#
#   colors      gives Konsole, KWrite and Kate the colors of Veil. Files that are already there are kept.
#   wheel-on    the mouse wheel on a title bar changes the transparency of the window
#   wheel-off   takes that back
cd "$(dirname "$0")" || exit 1
data=${XDG_DATA_HOME:-$HOME/.local/share}

add() {
    [ -e "$data/$2/$1" ] && return 1
    mkdir -p "$data/$2" && cp "$1" "$data/$2/"
}

colors() {
    # KWrite and Kate pick this one by themselves, because its background is the same as in the color scheme
    add veil.theme org.kde.syntax-highlighting/themes

    # Konsole needs a profile. Make it the default only once, and only if no other was chosen.
    add Veil.colorscheme konsole
    if add Veil.profile konsole && [ -z "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" ]; then
        kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile Veil.profile
    fi
}

wheel() {
    kwriteconfig6 --file kwinrc --group MouseBindings --key CommandTitlebarWheel "$@"
    dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure
}

case $1 in
    colors) colors ;;
    wheel-on) wheel 'Change Opacity' ;;
    wheel-off) [ "$(kreadconfig6 --file kwinrc --group MouseBindings --key CommandTitlebarWheel)" = 'Change Opacity' ] && wheel --delete '' ;;
esac
exit 0
