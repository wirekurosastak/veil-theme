#!/usr/bin/env python3
"""What apply.sh does with the app style, each time in an empty home folder of its own. Nothing is shown or started. Run build.py first."""
import os, shutil, subprocess, sys, tempfile

APPS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../dist/plasma/plasmoids/wirekurosastak.dock/contents/apps')
EDITOR = 'KTextEditor Renderer'
failed = False


class Home:
    """An empty home folder. Only the programs started from here see it."""

    def __init__(self, folder, scheme='Veil'):
        self.home, self.apps = folder + '/home', folder + '/apps'
        self.so = self.home + '/.local/lib/veil/plugins/styles/veil.so'
        self.script = self.home + '/.config/plasma-workspace/env/veil-style.sh'
        os.makedirs(self.home + '/.config')
        shutil.copytree(APPS, self.apps)
        self.env = {'PATH': os.environ['PATH'], 'LANG': 'C.UTF-8', 'HOME': self.home, 'XDG_CONFIG_HOME': self.home + '/.config', 'XDG_DATA_HOME': self.home + '/.local/share',
                    'XDG_CACHE_HOME': folder + '/cache', 'XDG_CONFIG_DIRS': folder + '/defaults', 'DBUS_SESSION_BUS_ADDRESS': f'unix:path={folder}/none'}
        self.put('kdeglobals', 'General', 'ColorScheme', scheme)

    def run(self, *command):
        return subprocess.run(command, env=self.env, cwd=self.home, capture_output=True, text=True, timeout=20).stdout.strip()

    def put(self, *where):
        file, group, key, value = where
        self.run('kwriteconfig6', '--file', file, '--group', group, '--key', key, value)

    def get(self, file, group, key):
        return self.run('kreadconfig6', '--file', file, '--group', group, '--key', key)

    def apply(self, what):
        self.run('sh', self.apps + '/apply.sh', what)

    def login(self):
        self.env['QT_PLUGIN_PATH'] = self.run('sh', '-c', '. "$1"; printf %s "$QT_PLUGIN_PATH"', 'sh', self.script)

    style = property(lambda self: self.get('kdeglobals', 'KDE', 'widgetStyle'))
    menus = property(lambda self: self.get('breezerc', 'Style', 'MenuOpacity'))
    editor = property(lambda self: (self.get('kwriterc', EDITOR, 'Color Theme'), self.get('kwriterc', EDITOR, 'Auto Color Theme Selection')))
    files = property(lambda self: (os.path.exists(self.so), os.path.exists(self.script)))


def check(name, got, wanted):
    global failed
    print(('ok    ' if got == wanted else 'FAIL  ') + name + ('' if got == wanted else f': {got}, wanted {wanted}'))
    failed = failed or got != wanted


def version_hash(name):
    """The number the linker knows a version by"""
    h = 0
    for c in name:
        h = (h << 4) + c
        g = h & 0xf0000000
        h = (h ^ (g >> 24)) & ~g & 0xffffffff
    return h.to_bytes(4, 'little')


GLASS, AUTOMATIC = ('Veil Glass', 'false'), ('', '')

with tempfile.TemporaryDirectory() as folder:
    h = Home(folder)
    h.apply('style-on')
    check('first time: style, files, menus', (h.style, h.files, h.menus), ('Veil', (True, True), '60'))
    check('KWrite waits for the login', h.editor, AUTOMATIC)
    h.login()
    h.apply('style-on')
    check('after the login: path and KWrite', (h.env['QT_PLUGIN_PATH'], h.editor), (h.home + '/.local/lib/veil/plugins', GLASS))
    h.put('kdeglobals', 'General', 'ColorScheme', 'BreezeLight')
    h.apply('style-on')
    check('another color scheme: KWrite follows, the style stays', (h.style, h.editor), ('Veil', AUTOMATIC))
    h.put('kdeglobals', 'General', 'ColorScheme', 'Veil')
    h.apply('style-on')
    check('and back', h.editor, GLASS)
    before = os.stat(h.so).st_ino
    h.apply('style-on')
    check('the same file is not copied again', os.stat(h.so).st_ino, before)
    with open(h.so, 'rb') as used:
        size = os.fstat(used.fileno()).st_size
        with open(h.apps + '/veil.so', 'ab') as new:
            new.write(b'x')
        h.apply('style-on')
        check('an update replaces the file, and leaves the one in use alone', (os.stat(h.so).st_size, os.fstat(used.fileno()).st_size), (size + 1, size))
    h.put('kdeglobals', 'KDE', 'widgetStyle', 'Breeze')
    h.apply('style-on')
    check('Breeze chosen by hand is kept', (h.style, h.editor), ('Breeze', AUTOMATIC))
    h.put('kdeglobals', 'KDE', 'widgetStyle', 'Veil')
    h.apply('style-on')
    h.apply('style-off')
    check('switched off: all is gone', (h.style, h.files, h.menus, h.editor), ('Breeze', (False, False), '', AUTOMATIC))
    h.apply('style-on')
    check('and on again', (h.style, h.files), ('Veil', (True, True)))

with tempfile.TemporaryDirectory() as folder:
    h = Home(folder)
    h.put('kdeglobals', 'KDE', 'widgetStyle', 'Fusion')
    h.apply('style-on')
    check('an app style of your own is kept', (h.style, h.files), ('Fusion', (False, False)))

with tempfile.TemporaryDirectory() as folder:
    h = Home(folder, 'BreezeDark')
    h.apply('style-on')
    check('nothing happens without Veil', (h.style, h.files), ('', (False, False)))

with tempfile.TemporaryDirectory() as folder:
    h = Home(folder)
    h.put('kwriterc', EDITOR, 'Auto Color Theme Selection', 'false')
    h.put('kwriterc', EDITOR, 'Color Theme', 'Dracula')
    h.put('breezerc', 'Style', 'MenuOpacity', '80')
    h.apply('style-on')
    h.login()
    h.apply('style-on')
    check('an editor theme and menus of your own are kept', (h.style, h.editor, h.menus), ('Veil', ('Dracula', 'false'), '80'))
    h.apply('style-off')
    check('also when it is switched off', (h.style, h.editor, h.menus), ('Breeze', ('Dracula', 'false'), '80'))

# a Qt that is too old: the linker does not find the version that the file asks for
with tempfile.TemporaryDirectory() as folder:
    h = Home(folder)
    with open(h.apps + '/veil.so', 'r+b') as f:
        data = f.read()
        built = sorted(set(part[:7] for part in data.split(b'\0') if part.startswith(b'Qt_6.')))[-1]
        other = built[:-2] + b'99'
        f.seek(0)
        f.write(data.replace(built, other).replace(version_hash(built), version_hash(other)))
    h.apply('style-on')
    check(f'built with {built.decode()}, and Qt is older: nothing changes', (h.style, h.files), ('', (False, False)))

with tempfile.TemporaryDirectory() as folder:
    h = Home(folder)
    with open(h.apps + '/veil.so', 'r+b') as f:
        f.seek(18)
        f.write(b'\xb7\0')      # ARM
    h.apply('style-on')
    check('another processor: nothing changes', (h.style, h.files), ('', (False, False)))

sys.exit(failed)
