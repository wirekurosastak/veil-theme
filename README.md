# Veil

A dark global theme for Plasma 6.8: familiar Breeze, refined. Dark glass, slate blue neutrals, one quiet accent.

![Veil](store/pictures/1-menu.png)

- **Glass you can read.** One strength for the panel, the menu and every popup. Normal text keeps 4.5:1 contrast even with a white window right behind it.
- **Everything matches.** Desktop widgets, notifications, lock screen, KWrite, Kate and Konsole follow the same colors. (KWrite and Kate are KDE's text editors.)
- **Yours to change.** The style follows your color scheme and accent color, light ones too, and works on every screen edge.

## Install

From the source: `./install.sh`, then System Settings > Colors & Themes > Global Theme > Veil.
Tick "Desktop and window layout" to get the floating panel as well, and the colors for Konsole, KWrite and Kate. Your own files and your own default Konsole profile are kept.

A global theme cannot set these, so they are up to you:
- Konsole, if you already had a default profile: Settings > Manage Profiles > Veil > Set as Default.
- See-through menus: Application Style > Breeze > Configure > Transparency.
- A hard horizontal line while the start menu opens: Plasma cuts the sliding menu off at the panel, and a short panel does not hide that. Turn off Desktop Effects > Sliding popups, then popups fade in.
- Choppy animations on a fast monitor next to a slow one: Qt times them by the first screen. Put `export QSG_USE_SIMPLE_ANIMATION_DRIVER=1` into `~/.config/plasma-workspace/env/smooth.sh` and log in again. Then every monitor uses its own refresh rate.

## Build

Needs Breeze, Python 3 and the Ant-Dark icon set in `~/.local/share/icons`.

| Command | What it does |
|---|---|
| `python3 build.py` | writes the theme to `dist/`, laid out like `~/.local/share` |
| `python3 check.py` | checks it: contrast, margins, missing parts, licenses, the widget |
| `python3 package.py` | builds, checks, and packs the store uploads into `release/` |
| `test/screens.sh` | takes the pictures in `store/pictures/` in isolated sessions, about 15 seconds |
| `test/lab.sh start` | an isolated Plasma with Veil installed from `release/`, to try things in |
| `wallpaper/render.sh` | renders the wallpaper again |

The look is set in few places: `glass.py` (strength of the glass, edge, shadow), `colors.py` (color scheme), `frames.py` (highlights, buttons, taskbar), `icons.py` (app icons).

To publish, follow [store/README.md](store/README.md). Licenses and sources are in [CREDITS.md](CREDITS.md).
