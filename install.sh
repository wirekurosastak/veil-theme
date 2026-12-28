#!/bin/bash
# Installs Veil for the current user. Nothing is applied or restarted.
cd "$(dirname "$0")" || exit 1
[ -d dist ] || python3 build.py || exit 1
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
for part in plasma/desktoptheme/veil plasma/look-and-feel/veil icons/veil wallpapers/veil; do
    mkdir -p "$DATA/${part%/*}" && rm -rf "${DATA:?}/$part" && cp -a "dist/$part" "$DATA/$part" || exit 1
done
for part in color-schemes konsole org.kde.syntax-highlighting/themes; do mkdir -p "$DATA/$part" && cp dist/$part/* "$DATA/$part/" || exit 1; done
WIDGET=plasma/plasmoids/wirekurosastak.dock
mkdir -p "$DATA/${WIDGET%/*}" && rm -rf "${DATA:?}/$WIDGET" && cp -a widgets/wirekurosastak.dock "$DATA/$WIDGET" || exit 1
echo "Veil is installed. Apply it in System Settings > Colors & Themes > Global Theme."
echo "Already using it? Log in again, or run: systemctl --user restart plasma-plasmashell"
