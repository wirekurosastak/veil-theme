# Publishing Veil on store.kde.org

1. Run `python3 package.py`, then `test/screens.sh`, then `python3 package.py` again (the previews go into the global theme).
2. Upload the five parts below, in any order. Each one gets a number: it is in the address, `store.kde.org/p/NUMBER`.
3. Write the numbers into `ids.json`, run `python3 package.py` once more, and upload the global theme. It then installs the parts by itself.
4. Test it: System Settings > Global Theme > Get New, on a fresh user account.

For updates: raise `VERSION` in `build.py` (Plasma keeps old graphics otherwise), and the version in the widget's `metadata.json` when the widget changed.

Update the existing store page, do not create a new one: people who have the theme are only told about new files there. Never change the ids `veil` and `wirekurosastak.dock`.

On the page, Edit Product > Files: add the new file, fill in its version, then remove the old one. Give the new file a name of its own first, such as `veil-global-theme-2.3.tar.gz`. The site puts a date into a name it already knows, and that breaks `.tar.gz`.

Categories are named as Plasma's own download dialogs list them; the site calls some of them differently. Pictures are in `pictures/`, the site takes five at most and one at a time. Names may not have brackets in them. Fill in the version of the file too, not only the version of the product.

| Upload | Page | File in `release/` | Category | License | Key in `ids.json` |
|---|---|---|---|---|---|
| Veil Plasma Style | https://store.kde.org/p/2385610 | `veil-plasma-style.tar.gz` | Plasma Theme | LGPLv3 | `plasma-themes` |
| Veil Color Scheme | https://store.kde.org/p/2385609 | `Veil.colors` | KDE Color Scheme | LGPLv2 | `colorschemes` |
| Veil Icons | https://store.kde.org/p/2385611 | `veil-icons.tar.gz` | KDE Icon Theme | GPLv3 | `icons` |
| Veil Wallpaper | https://store.kde.org/p/2385613 | `veil-wallpaper.tar.gz` | KDE Wallpaper (other) | CC-BY-SA | `wallpaper` |
| Dock Hover Effect | https://store.kde.org/p/2385612 | `wirekurosastak.dock.plasmoid` | Plasma 6 Extensions | GPLv2 or later | `plasmoids` |
| **Veil** (global theme) | https://store.kde.org/p/2385614 | `veil-global-theme.tar.gz` | Global Themes (Plasma 6) | GPLv3 | upload last |

## Texts

### Veil (global theme)
Pictures: 1-menu, 2-apps, 3-widgets, 4-lockscreen, notifications

> Familiar Plasma, refined: clear glass, slate blue, one quiet accent.
>
> - Clear, softly blurred glass that lets your wallpaper and windows shine through
> - Popups, desktop widgets, notifications and the lock screen all match
> - Follows your accent color, and works on every screen edge
> - Konsole, KWrite and Kate get matching colors
> - Glass side panels in Dolphin, KWrite, System Settings and other KDE apps, after the next login (64-bit Intel and AMD, Qt 6.12)
> - A calm floating panel, with the start menu in the middle. Tick "Desktop and window layout" while applying to get it, and the wallpaper and the colors for Konsole, KWrite and Kate
>
> Made for Plasma 6.8.
>
> Icons: Ant by EliverLara and deepin-icon-theme by Deepin Technology, GPLv3, recolored. Shapes of the controls: Breeze by the KDE Visual Design Group.

Tags: dark, glass, blur, slate, blue, minimal, plasma6, breeze

### Veil Plasma Style
Pictures: 1-menu, calendar, volume, notifications, 3-widgets

> Breeze, seen through clear glass. Soft edges, popup headers, a matching analog clock. Uses your color scheme and accent color, dark or light. Part of the Veil global theme.

### Veil Color Scheme
Pictures: 2-apps

> Slate blue neutrals with one ice blue accent. All text has at least 4.5:1 contrast on its background. Part of the Veil global theme.

### Veil Icons
Pictures: 1-menu, 2-apps

> Breeze Dark with calm new icons for Settings, Discover, Files, Terminal, KWrite, KCalc, System Monitor, Gwenview and KMail. Shapes from Ant by EliverLara and deepin-icon-theme by Deepin Technology (GPLv3), recolored. Needs Breeze Dark. Part of the Veil global theme.

### Veil Wallpaper
Pictures: the wallpaper itself

> Sheer cloth folding in the dark. Made for the Veil global theme. 1920x1080, 3840x2160, 3840x2400 and 5120x2160.

### Dock Hover Effect
Pictures: 2-apps

> The app icon under the mouse grows a little, like in a dock, a small number shows how many windows an app has, another one on the left its notifications, and the minimize animation always flies to the right icon. The start menu opens over the middle of the panel, notifications appear in the middle of the screen, and scrolling on a title bar changes the transparency of the window. The network icon hides while a cable works: it comes back on Wi-Fi or without internet. Animations use the refresh rate of each monitor, also with a slow one next to a fast one. Add it to your panel. It is invisible, right-click it in edit mode for the settings: all of this can be turned off there.
>
> With a Veil color scheme it also adds the Veil colors to Konsole, KWrite and Kate, and Konsole follows when you switch themes. It also brings the app style of Veil: Breeze with glass side panels in Dolphin, KWrite, System Settings and other KDE apps, from the next login. That part is compiled code, its source is at https://github.com/wirekurosastak/veil-theme in the folder style. It needs a 64-bit Intel or AMD processor and Qt 6.12, elsewhere apps stay as they are. With the Veil global theme the lock screen gets its wallpaper too. Files that are already there, and a default profile or lock screen picture of your own, are kept.
