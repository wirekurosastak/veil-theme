# Changes

## Veil 2.5, Dock Hover Effect 1.12
- Dolphin, KWrite, KCalc, System Settings and other KDE apps are made of glass too: side panels and status bars as clear as the panel, the content darker, so that it stays easy to read. The widget brings this app style, and apps use it from the next login. It can be turned off in the widget's settings.
- Menus of apps are see-through, unless you chose a strength yourself.
- Needs a 64-bit Intel or AMD processor and Qt 6.12. Elsewhere apps keep the plain Breeze style. An app style of your own is kept.

## Dock Hover Effect 1.11.1
- The icon under the mouse stays sharp while its app starts, and after that too. Before, it was a stretched small picture until the mouse left.

## Dock Hover Effect 1.11
- Notifications appear in the middle of the screen. Plasma puts them at the right end of the panel, which looks off under a short panel. A place you chose yourself is kept.
- The number of notifications moved to the left corner of the icon and is filled with the accent color. Before, it sat right above the number of windows and looked the same, and covered it while the app played sound.

## Dock Hover Effect 1.10.3
- The icon under the mouse is drawn in its larger size, so it stays sharp. Before, the small picture was stretched.
- A clear, bolder speaker on apps that play sound. It is a twin of the number of windows: same size, same ground, right above it. Click it to mute, as before.

## 2.4.1
- The progress on an app icon, for example while files are copied, grows evenly. Before, its round ends slid over each other below about 60%.
- An icon keeps its size when a badge appears on it (Dock Hover Effect 1.10.2).
- With the dock widget the progress is a small round bar in the place of the line under the icon, instead of a box behind it.

## Dock Hover Effect 1.10.1
- Same as 1.10. The store gave some people the files of 1.9 under the name 1.10, and this brings them the right ones.

## Dock Hover Effect 1.10
- An icon grows only once a click would reach it, and stays large while the mouse is on it. Its neighbours stay as they are. Before, it shrank again when its tooltip appeared.
- The lock screen shows the Veil wallpaper too, also where the distribution sets its own picture, like Fedora. A picture you chose yourself is kept.

## Dock Hover Effect 1.9
- Smooth animations on every monitor, for example when you go from one tray popup to another. Qt times them by the first monitor, so a slow one in that place made them choppy on the fast one too. Works from the next login, on by default.

## Dock Hover Effect 1.8
- Konsole follows the theme: it leaves the Veil profile when you switch to another theme, and takes it again when you come back. A default profile of your own is never touched.
- Everything in the settings is on from the start: also the start menu in the middle, and the mouse wheel on title bars. The Veil colors are only added while a Veil color scheme is in use.

## 2.4
- Clearer glass on the panel, the menu, popups, tooltips and desktop widgets. Text over a white window has less contrast than before (2.8 instead of 4.6).
- The start menu opens over the middle of the panel, also when the panel gets long (Dock Hover Effect 1.7).

## Dock Hover Effect 1.6.1
- The transparency setting leaves the blur of Konsole alone: it starts as dark as before, and gets clear as you scroll.

## Dock Hover Effect 1.6
- New setting, off by default: scroll on a title bar to change the transparency of the window.
- The panel no longer keeps redrawing itself while the mouse rests on it.

## 2.3
- Konsole, KWrite and Kate get their Veil colors together with the desktop layout. Nothing to copy by hand. Files you already have, and your own default Konsole profile, are kept.

## 2.2
- The panel is a little taller, and the app icons grow with it instead of staying at 32 pixels.
- Popups keep their round corners when a window touches the panel.

## 2.1
- The number of open windows is shown on the icon of an app, from two up. It replaces the small dark dot.
- The open tab and the widget whose popup is open are marked with one short line, like the active app. The boxes of 2.0 are gone.
- App icons keep their colors under the mouse. They grow, that is enough.
- The media player icon stays behind the tray's arrow.
- The dock effect needs about half as much processor time.

## 2.0
Looks
- New wallpaper, made for Veil, in four screen shapes up to 5120x2160.
- Popups have proper headers and footers. Earlier versions lost them.
- The open tab, and the widget whose popup is open, get a soft highlight instead of a thin line.
- A longer line marks the active app in the taskbar, a short one the other running apps.
- New analog clock face, snap preview, pager, menu bar and group frames.
- KWrite, KCalc, System Monitor, Gwenview and KMail icons join the set.
- KWrite and Kate use Veil's colors by themselves.

Works better
- Text on the glass stays readable over bright windows: contrast over a white page went from about 3 to more than 5.
- Desktop widgets have the color of the glass, not gray.
- The network icon still shows only on Wi-Fi or without internet, but Plasma's own widget is used for it. The copied one is gone, so Plasma updates cannot break it.
- The dock effect has settings: how much icons grow, and the network rule.
- The global theme brings its colors along even if the separate color scheme is missing.
