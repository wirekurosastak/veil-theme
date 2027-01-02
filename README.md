# Veil

A dark global theme for Plasma 6.8: familiar Breeze, refined. Clear glass, slate blue neutrals, one quiet accent.

![Veil](store/pictures/1-menu.png)

- **Clear glass.** One strength for the panel, the menu and every popup: your wallpaper and windows shine through, softly blurred.
- **Everything matches.** Desktop widgets, notifications, lock screen, KWrite, Kate and Konsole follow the same colors. (KWrite and Kate are KDE's text editors.)
- **Apps too.** Dolphin, KWrite, System Settings and other KDE apps get glass side panels: Breeze draws them, the app style of Veil only makes the ground see-through.
- **Yours to change.** The style follows your color scheme and accent color, light ones too, and works on every screen edge.

## Install

From the source: `./install.sh`, then System Settings > Colors & Themes > Global Theme > Veil.
Tick "Desktop and window layout" to get the floating panel as well, and the colors for Konsole, KWrite and Kate. Your own files and your own default Konsole profile are kept.

The app style comes with the widget in the panel, and works after you log in again. It is compiled code (source in `style/`), for 64-bit Intel and AMD and Qt 6.12 or newer; elsewhere apps stay plain Breeze. To turn it off, use the settings of the widget. If apps do not start because of it: delete `~/.local/lib/veil` and log in again.

A global theme cannot set these, so they are up to you:
- Konsole, if you already had a default profile: Settings > Manage Profiles > Veil > Set as Default.
- A hard horizontal line while the start menu opens: Plasma cuts the sliding menu off at the panel, and a short panel does not hide that. Turn off Desktop Effects > Sliding popups, then popups fade in.

## Build

Needs Breeze, Python 3, the Ant-Dark icon set in `~/.local/share/icons`, and for the app style CMake, a C++ compiler and the development packages of Qt 6, KWindowSystem and KColorScheme.

| Command | What it does |
|---|---|
| `python3 build.py` | writes the theme to `dist/`, laid out like `~/.local/share` |
| `python3 check.py` | checks it: contrast, margins, missing parts, licenses, the widget |
| `python3 package.py` | builds, checks, and packs the store uploads into `release/` |
| `test/screens.sh` | takes the pictures in `store/pictures/` in isolated sessions, about 15 seconds |
| `test/lab.sh start` | an isolated Plasma with Veil installed from `release/`, to try things in |
| `test/style.py` | checks when the widget turns the app style on and off, and what it leaves alone |
| `test/glass.sh FOLDER` | the app style from install to the next login, in an isolated session, with pictures |
| `wallpaper/render.sh` | renders the wallpaper again |

The look is set in few places: `glass.py` (strength of the glass, edge, shadow), `colors.py` (color scheme), `frames.py` (highlights, buttons, taskbar), `icons.py` (app icons), `style/veilstyle.cpp` (glass in apps).

To publish, follow [store/README.md](store/README.md). Licenses and sources are in [CREDITS.md](CREDITS.md).
