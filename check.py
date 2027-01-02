#!/usr/bin/env python3
"""Checks dist/ and the widget before a release. Exits with 1 if anything is wrong. Takes a few seconds."""
import concurrent.futures, configparser, glob, gzip, json, os, re, shutil, subprocess, sys, tempfile
import xml.etree.ElementTree as ET

os.chdir(os.path.dirname(os.path.abspath(__file__)))
import colors, editor, glass, terminal

STYLE, BREEZE = 'dist/plasma/desktoptheme/veil/', '/usr/share/plasma/desktoptheme/default/'
problems = []


def check(name, bad):
    """bad: a list (or anything else that is empty when all is well)"""
    print(('ok    ' if not bad else 'FAIL  ') + name + (f': {bad}' if bad else ''))
    if bad:
        problems.append(name)


def skip(name, why):
    print(f'skip  {name}: {why}')


def read(path):
    return gzip.open(path).read() if path.endswith('z') else open(path, 'rb').read()


def ids(path):
    return {e.get('id') for e in ET.fromstring(read(path)).iter() if e.get('id')}


# --- graphics
svgs = glob.glob('dist/**/*.svg*', recursive=True)
broken = []
for f in svgs:
    try:
        ET.fromstring(read(f))
    except Exception as e:
        broken.append(f'{f}: {e}')
check(f'{len(svgs)} SVG files can be read', broken)

part = re.compile(r'(^|-)(top|bottom|left|right|center|topleft|topright|bottomleft|bottomright)$|-(margin|inset)$|^hint-focus|-line$|handle')
unused = re.compile(r'^path|^thick|^border-bottomleft$|^hint-tile-center$|toolbutton-pressed-center$')
missing = []
for f in glob.glob(STYLE + '**/*.svgz', recursive=True):
    original = BREEZE + f[len(STYLE):]
    if os.path.exists(original):
        lost = {i for i in ids(original) - ids(f) if part.search(i) and not unused.search(i)}
        if 'plasmoidheading' in f:                       # margins without header- or footer- in front are not used
            lost = {i for i in lost if not i.startswith('hint-')}
        if lost:
            missing.append((f[len(STYLE):], sorted(lost)[:6]))
check('every part Breeze draws is there', missing)

# Plasma hides popup headers when a theme brings the popup background but not the headers
check('popups have their headers', not os.path.exists(STYLE + 'widgets/plasmoidheading.svgz'))


def margins(style):
    """What Plasma itself reads from the frames, in an empty profile"""
    with tempfile.TemporaryDirectory() as home:
        for d in ('config', 'cache', 'data/plasma/desktoptheme', 'run'):
            os.makedirs(f'{home}/{d}', mode=0o700)
        if style:
            shutil.copytree(style, home + '/data/plasma/desktoptheme/veil')
            open(home + '/config/plasmarc', 'w').write('[Theme]\nname=veil\n')
        env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=home + '/config', XDG_CACHE_HOME=home + '/cache', XDG_DATA_HOME=home + '/data', XDG_RUNTIME_DIR=home + '/run',
                   QT_QPA_PLATFORM='offscreen', QT_FORCE_STDERR_LOGGING='1')
        out = subprocess.run(['qml-qt6', 'test/margins.qml'], env=env, capture_output=True, text=True, timeout=40).stderr
        return dict(re.findall(r'FRAME (\S+) (margins .*)', out))


if shutil.which('qml-qt6'):
    with concurrent.futures.ThreadPoolExecutor() as pool:
        breeze, veil = pool.map(margins, (None, STYLE))
    check(f'{len(veil)} frames have the same margins as Breeze', [(k, v, veil.get(k)) for k, v in breeze.items() if veil.get(k) != v] or (not veil and 'nothing measured'))
else:
    skip('margins', 'qml-qt6 is not installed')

# --- readability
rgb = colors.h
TEXT, BASE, ACCENT = colors.FG['ForegroundNormal'], colors.BG['Window'][0], colors.FG['DecorationFocus']
unreadable = []
for place, tint, sheen in (('top', glass.TINT[0], glass.SHEEN[0]), ('header', glass.TINT[0], glass.SHEEN[1]), ('bottom', glass.TINT[1], glass.SHEEN[3])):
    behind = glass.composite((128, 128, 128), tint, sheen, rgb(BASE), rgb(ACCENT))
    contrast = colors.ratio(TEXT, ''.join(f'{round(v):02x}' for v in behind))
    if contrast < 4.5:
        unreadable.append(f'{place} {contrast:.1f}')
check('text on the glass is readable (4.5:1) over a medium gray window', unreadable)
check('text colors have 4.5:1 contrast on app backgrounds',
      [(g, k) for g, (b, _) in colors.BG.items() if g != 'Selection' for k, v in colors.FG.items() if k.startswith('Foreground') and colors.ratio(v, b) < 4.5])
check('terminal colors have 4.5:1 contrast', [i for i, (n, b) in enumerate(terminal.C) if i and colors.ratio(n, terminal.BG) < 4.5])
check('editor colors have 4.5:1 contrast', editor.low_contrast())
theme = json.load(open('dist/org.kde.syntax-highlighting/themes/veil.theme'))
check('KWrite and Kate will find the editor theme (same background as the color scheme)', theme['editor-colors']['BackgroundColor'] != '#' + colors.BG['View'][0])

rc = configparser.ConfigParser()
rc.read(STYLE + 'plasmarc')
check('desktop widgets keep their glass color', rc.get('ContrastEffect', 'contrast', fallback='') != '1.0')

# --- packages
meta = glob.glob('dist/**/metadata.json', recursive=True)
wrong = []
for f in meta:
    k = json.load(open(f))['KPlugin']
    if k['Id'] != os.path.basename(os.path.dirname(f)) or not re.fullmatch(r'(L?GPL-[23]\.[01]-(only|or-later)|CC-BY-SA-4\.0)', k.get('License', '')):
        wrong.append(f'{f}: {k["Id"]}, {k.get("License")}')
check(f'{len(meta)} metadata files: id matches the folder, SPDX license', wrong)

# without the package type Plasma cannot update an installed package
check('packages can be updated', [f for f in meta if 'wallpapers' not in f and not json.load(open(f)).get('KPackageStructure')])

defaults = open('dist/plasma/look-and-feel/veil/contents/defaults').read()
parts = ['dist/color-schemes/Veil.colors', 'dist/icons/veil/index.theme', STYLE + 'metadata.json', 'dist/wallpapers/veil/metadata.json']
check('the global theme points at parts that exist', [p for p in parts if not os.path.exists(p)] or ('ColorScheme=Veil' not in defaults or defaults.count('=veil') != 3) and 'defaults')

index = open('dist/icons/veil/index.theme').read()
folders = re.search(r'^Directories=(.*)$', index, re.M)[1].split(',')
check('icon folders are listed, no dead links', [f for f in glob.glob('dist/icons/veil/**/*.svg', recursive=True) if not os.path.exists(f)]
      + [d for d in folders if not os.path.isdir('dist/icons/veil/' + d) or f'[{d}]' not in index])

try:
    from PIL import Image
    sizes = [f for f in glob.glob('dist/wallpapers/veil/contents/images/*') if 'x'.join(map(str, Image.open(f).size)) != os.path.splitext(os.path.basename(f))[0]]
    check('wallpaper files have the size in their name', sizes)
except ImportError:
    skip('wallpaper sizes', 'python3-pillow is not installed')

secret = re.compile(rb'/home/|[\w.]+@gmail')
check('no private paths or addresses', [f for top in ('dist', 'widgets') for r, _, fs in os.walk(top) for f in (os.path.join(r, x) for x in fs)
                                        if not f.endswith(('.png', '.jpg')) and secret.search(re.sub(rb'(?m)^.*SPDX-FileCopyrightText.*$', b'', read(f)))])

# --- widget
apps = 'dist/plasma/plasmoids/wirekurosastak.dock/contents/apps/'
check('the widget brings the Konsole and Kate colors, and the app style', [f for f in ('apply.sh', 'Veil.colorscheme', 'Veil.profile', 'veil.theme', 'veil-glass.theme', 'veil.so') if not os.path.exists(apps + f)])
ldd = subprocess.run(['ldd', apps + 'veil.so'], env=dict(os.environ, LC_ALL='C'), capture_output=True, text=True)
check('the app style finds all it needs', [l.strip() for l in (ldd.stdout + ldd.stderr).splitlines() if 'not ' in l] or ldd.returncode)
if lint := shutil.which('qmllint-qt6'):
    faults = []
    for q in glob.glob('widgets/*/contents/**/*.qml', recursive=True):
        r = subprocess.run([lint, '--json', '-', q], capture_output=True, text=True)
        try:
            faults += [f'{q}:{w.get("line")} {w["message"]}' for fl in json.loads(r.stdout)['files'] for w in fl['warnings'] if w['type'] == 'critical' or w.get('id') == 'syntax']
        except Exception as e:
            faults.append(f'{q} {e} {r.stderr[:200]}')
    check('widget has no QML syntax errors', faults)
else:
    skip('QML syntax', 'qmllint-qt6 is not installed')
if runner := shutil.which('qmltestrunner-qt6'):
    for test in sorted(glob.glob('test/tst_*.qml')):
        r = subprocess.run([runner, '-input', test], env=dict(os.environ, QT_QPA_PLATFORM='offscreen', QT_FORCE_STDERR_LOGGING='1'), capture_output=True, text=True, timeout=40)
        out = r.stdout + r.stderr
        check(f'widget test {os.path.basename(test)}', [l for l in out.splitlines() if l.startswith('FAIL')] or (r.returncode and out[-300:]))
else:
    skip('widget tests', 'qmltestrunner-qt6 is not installed')

print('\n' + (f'{len(problems)} problem(s)' if problems else 'all checks passed'))
sys.exit(bool(problems))
