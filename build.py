#!/usr/bin/env python3
"""Builds the Veil theme into dist/ (same layout as ~/.local/share)."""
import glob, json, os, shutil, subprocess

os.chdir(os.path.dirname(os.path.abspath(__file__)))
import clock, colors, controls, editor, frames, glass, icons, panelshape, terminal

VERSION = '2.5'
ID = 'veil'
WIDGET = 'wirekurosastak.dock'
DIST = 'dist/'
STYLE, GLOBAL, WALL = f'{DIST}plasma/desktoptheme/{ID}/', f'{DIST}plasma/look-and-feel/{ID}/', f'{DIST}wallpapers/{ID}/'
AUTHOR, BREEZE = {'Name': 'wirekurosastak'}, {'Name': 'KDE Visual Design Group'}

DEFAULTS = f'''[kdeglobals][KDE]
widgetStyle=Veil

[kdeglobals][General]
ColorScheme=Veil

[kdeglobals][Icons]
Theme={ID}

[plasmarc][Theme]
name={ID}

[Wallpaper]
Image={ID}

[kcminputrc][Mouse]
cursorTheme=breeze_cursors

[kwinrc][org.kde.kdecoration2]
library=org.kde.breeze
theme=Breeze

[ksplashrc][KSplash]
Engine=none
Theme=None
'''


def metadata(folder, plugin, **extra):
    with open(folder + 'metadata.json', 'w') as f:
        json.dump({**extra, 'KPlugin': {'Id': ID, 'Name': 'Veil', **plugin}}, f, indent=4, ensure_ascii=False)
        f.write('\n')


def dependencies():
    """The other uploads, so the global theme brings them along. The numbers are in store/ids.json."""
    with open('store/ids.json') as f:
        return [f'kns://{category}.knsrc/api.kde-look.org/{number}' for category, number in json.load(f).items() if number]


def plasma_style():
    os.makedirs('build', exist_ok=True)
    for part, radius, shadow in (('widgets/panel-background', 12, glass.SHADOW_DEEP), ('dialogs/background', 12, glass.SHADOW_DEEP), ('widgets/tooltip', 9, glass.SHADOW_LOW)):
        for variant, tint in (('', glass.TINT_PLAIN), ('translucent/', glass.TINT), ('solid/', glass.TINT_SOLID)):
            frame = f'build/{variant.strip("/") or "plain"}-{radius}.svgz'
            panelshape.convert(variant + 'widgets/panel-background.svgz', frame, radius)
            glass.paint(frame, f'{STYLE}{variant}{part}.svgz', radius, tint, shadow)
    os.makedirs(STYLE + 'opaque/widgets')
    shutil.copy(panelshape.SRC + '/opaque/widgets/panel-background.svgz', STYLE + 'opaque/widgets/')
    frames.build(STYLE + 'widgets/', glass)
    controls.build(STYLE + 'widgets/')
    clock.build(STYLE + 'widgets/clock.svgz')
    shutil.copy('plasmarc', STYLE)
    metadata(STYLE, {'Description': 'Breeze, seen through clear glass', 'Authors': [AUTHOR, BREEZE], 'License': 'LGPL-2.1-or-later', 'Version': VERSION, 'EnabledByDefault': True}, **{'X-Plasma-API': '5.0', 'KPackageStructure': 'Plasma/Theme'})


def widget():
    """The dock widget also carries the Konsole and Kate colors, and the app style: a global theme cannot."""
    shutil.copytree('widgets/' + WIDGET, f'{DIST}plasma/plasmoids/{WIDGET}')
    for step in (['-S', 'style', '-B', 'build/style', '-DCMAKE_BUILD_TYPE=Release'], ['--build', 'build/style', '--parallel']):
        subprocess.run(['cmake', *step], check=True, stdout=subprocess.DEVNULL)
    subprocess.run(['strip', '--strip-unneeded', '-o', f'{DIST}plasma/plasmoids/{WIDGET}/contents/apps/veil.so', 'build/style/plugins/styles/veil.so'], check=True)
    for colours in glob.glob(DIST + 'konsole/*') + glob.glob(DIST + 'org.kde.syntax-highlighting/themes/*'):
        shutil.copy(colours, f'{DIST}plasma/plasmoids/{WIDGET}/contents/apps/')


def wallpaper():
    os.makedirs(WALL + 'contents/images')
    for picture in glob.glob('wallpaper/*x*.png'):
        shutil.copy(picture, WALL + 'contents/images/')
    metadata(WALL, {'Authors': [AUTHOR], 'License': 'CC-BY-SA-4.0'})


def global_theme():
    os.makedirs(GLOBAL + 'contents/layouts')
    os.makedirs(GLOBAL + 'contents/previews')
    shutil.copy('layout.js', GLOBAL + 'contents/layouts/org.kde.plasma.desktop-layout.js')
    shutil.copy(DIST + 'color-schemes/Veil.colors', GLOBAL + 'contents/colors')
    for picture in glob.glob('previews/*'):
        shutil.copy(picture, GLOBAL + 'contents/previews/')
    with open(GLOBAL + 'contents/defaults', 'w') as f:
        f.write(DEFAULTS)
    extra = {'KPackageStructure': 'Plasma/LookAndFeel'}
    if needed := dependencies():
        extra['X-KPackage-Dependencies'] = needed
    metadata(GLOBAL, {'Description': 'Familiar Plasma, refined: clear glass, slate blue, one quiet accent', 'Authors': [AUTHOR], 'License': 'GPL-3.0-or-later', 'Version': VERSION}, **extra)


if __name__ == '__main__':
    shutil.rmtree(DIST, ignore_errors=True)
    plasma_style()
    os.makedirs(DIST + 'color-schemes')
    colors.build(DIST + 'color-schemes/Veil.colors')
    icons.build(f'{DIST}icons/{ID}')
    terminal.build(DIST + 'konsole/')
    editor.build(DIST + 'org.kde.syntax-highlighting/themes/')
    widget()
    wallpaper()
    global_theme()
    print('built', sum(len(files) for _, _, files in os.walk(DIST)), 'files')
