# Publishing Veil on store.kde.org

1. Run `python3 package.py`, then `test/screens.sh`, then `python3 package.py` again (the previews go into the global theme).
2. Upload the five parts below, in any order. Each one gets a number: it is in the address, `store.kde.org/p/NUMBER`.
3. Write the numbers into `ids.json`, run `python3 package.py` once more, and upload the global theme. It then installs the parts by itself.
4. Test it: System Settings > Global Theme > Get New, on a fresh user account.

For updates: raise `VERSION` in `build.py` (Plasma keeps old graphics otherwise), and the version in the widget's `metadata.json` when the widget changed.

Update the existing store page, do not create a new one: people who have the theme are only told about new files there. Never change the ids `veil` and `wirekurosastak.dock`.

Categories are named as Plasma's own download dialogs list them. Pictures are in `pictures/`.

| Upload | File in `release/` | Category | License | Key in `ids.json` |
|---|---|---|---|---|
| Veil (Plasma style) | `veil-plasma-style.tar.gz` | Plasma Theme | LGPL | `plasma-themes` |
| Veil (color scheme) | `Veil.colors` | KDE Color Scheme | LGPL | `colorschemes` |
| Veil (icons) | `veil-icons.tar.gz` | KDE Icon Theme | GPLv3 | `icons` |
| Veil (wallpaper) | `veil-wallpaper.tar.gz` | KDE Wallpaper (other) | CC-BY-SA | `wallpaper` |
| Dock Hover Effect | `wirekurosastak.dock.plasmoid` | Plasma 6 Extensions | GPLv2 or later | `plasmoids` |
| **Veil (global theme)** | `veil-global-theme.tar.gz` | Global Themes (Plasma 6) | GPLv3 or later | upload last |
| Optional: terminal and editor | `veil-konsole-and-kate.zip` | Konsole color schemes | MIT | |

## Texts

### Veil (global theme)
Pictures: 1-menu, 2-apps, 3-widgets, 4-lockscreen, notifications, white-menu

> Familiar Plasma, refined: dark glass, slate blue, one quiet accent.
>
> - Glass you can read: text keeps its contrast even with a white window right behind it
> - Popups, desktop widgets, notifications and the lock screen all match
> - Follows your accent color, and works on every screen edge
> - A calm floating panel. Tick "Desktop and window layout" while applying to get it
>
> Made for Plasma 6.8. The text editors KWrite and Kate pick up the colors with the optional terminal and editor package. For Konsole, choose the Veil profile.
>
> Icons: Ant by EliverLara and deepin-icon-theme by Deepin Technology, GPLv3, recolored. Shapes of the controls: Breeze by the KDE Visual Design Group.

Tags: dark, glass, blur, slate, blue, minimal, plasma6, breeze

### Veil (Plasma style)
Pictures: 1-menu, calendar, volume, notifications, 3-widgets

> Breeze, seen through dark glass. Soft edges, readable text over any window, popup headers, a matching analog clock. Uses your color scheme and accent color, dark or light. Part of the Veil global theme.

### Veil (color scheme)
Pictures: 2-apps

> Slate blue neutrals with one ice blue accent. All text has at least 4.5:1 contrast on its background. Part of the Veil global theme.

### Veil (icons)
Pictures: 1-menu, 2-apps

> Breeze Dark with calm new icons for Settings, Discover, Files, Terminal, KWrite, KCalc, System Monitor, Gwenview and KMail. Shapes from Ant by EliverLara and deepin-icon-theme by Deepin Technology (GPLv3), recolored. Needs Breeze Dark. Part of the Veil global theme.

### Veil (wallpaper)
Pictures: the wallpaper itself

> Sheer cloth folding in the dark. Made for the Veil global theme. 1920x1080, 3840x2160, 3840x2400 and 5120x2160.

### Dock Hover Effect
Pictures: 2-apps

> The app icons of your panel grow a little under the mouse, like in a dock, a small number shows how many windows an app has, and the minimize animation always flies to the right icon. It can also hide the network icon while a cable works: it comes back on Wi-Fi or without internet. Add it to your panel. It is invisible, right-click it in edit mode for the settings.
