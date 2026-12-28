#!/usr/bin/env python3
"""Builds, checks and packs the store uploads into release/."""
import glob, os, shutil, subprocess, sys, tarfile, zipfile

os.chdir(os.path.dirname(os.path.abspath(__file__)))
for script in ('build.py', 'check.py'):
    if subprocess.run([sys.executable, script]).returncode:
        sys.exit(script + ' failed, nothing was packed')
shutil.rmtree('release', ignore_errors=True)
os.makedirs('release')


def anonymous(entry):
    entry.uid = entry.gid = 0
    entry.uname = entry.gname = ''
    return entry


def pack(name, source, *licenses):
    folder = os.path.basename(source)
    with tarfile.open(f'release/{name}.tar.gz', 'w:gz') as archive:
        archive.add(source, folder, filter=anonymous)
        for extra in ('CREDITS.md', *(f'LICENSES/{x}.txt' for x in licenses)):
            archive.add(extra, f'{folder}/{os.path.basename(extra)}', filter=anonymous)


pack('veil-global-theme', 'dist/plasma/look-and-feel/veil', 'GPL-3.0-or-later')
pack('veil-plasma-style', 'dist/plasma/desktoptheme/veil', 'LGPL-2.1-or-later')
pack('veil-icons', 'dist/icons/veil', 'GPL-3.0-or-later', 'LGPL-3.0-or-later')
pack('veil-wallpaper', 'dist/wallpapers/veil', 'CC-BY-SA-4.0')
shutil.copy('dist/color-schemes/Veil.colors', 'release/')
with zipfile.ZipFile('release/veil-konsole-and-kate.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for f in ('dist/konsole/Veil.colorscheme', 'dist/konsole/Veil.profile', 'dist/org.kde.syntax-highlighting/themes/veil.theme', 'store/konsole-and-kate.txt'):
        z.write(f, 'README.txt' if f.endswith('.txt') else os.path.basename(f))
for widget in glob.glob('widgets/*'):
    with zipfile.ZipFile(f'release/{os.path.basename(widget)}.plasmoid', 'w', zipfile.ZIP_DEFLATED) as z:
        for f in sorted(glob.glob(widget + '/**', recursive=True)):
            if os.path.isfile(f):
                z.write(f, os.path.relpath(f, widget))
for leftover in ('build', '__pycache__'):
    shutil.rmtree(leftover, ignore_errors=True)
print('\n'.join(f'{os.path.getsize(f) / 1024:8.0f} KiB  {f}' for f in sorted(glob.glob('release/*'))))
