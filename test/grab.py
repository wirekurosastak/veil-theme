#!/usr/bin/env python3
"""grab.py FILE [WxH+X+Y]   screenshot straight from KWin, in a tenth of a second
grab.py --panel            waits until the panel is on the screen (25 seconds at most)

KWin allows it only because the lab sets KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1."""
import os, re, sys, threading, time
import dbus
from PIL import Image, ImageStat


def screen():
    reader, writer = os.pipe()
    data = bytearray()

    def receive():
        with os.fdopen(reader, 'rb') as f:
            data.extend(f.read())
    thread = threading.Thread(target=receive)
    thread.start()
    kwin = dbus.Interface(dbus.SessionBus().get_object('org.kde.KWin', '/org/kde/KWin/ScreenShot2'), 'org.kde.KWin.ScreenShot2')
    info = kwin.CaptureWorkspace(dbus.Dictionary({'native-resolution': True, 'include-cursor': False}, signature='sv'), dbus.types.UnixFd(writer), timeout=8)
    os.close(writer)
    thread.join(8)
    order = 'BGRA' if int(info['format']) in (4, 5, 6) else 'RGBA'      # QImage formats 4 to 6 are (A)RGB32
    return Image.frombuffer('RGBA', (int(info['width']), int(info['height'])), bytes(data), 'raw', order, int(info['stride']), 1).convert('RGB')


if sys.argv[1] == '--panel':
    end = time.time() + 25
    while time.time() < end:
        image = screen()
        w, h = image.size
        strip = image.crop((w * 45 // 100, h * 955 // 1000, w * 55 // 100, h * 985 // 1000)).convert('L')
        if ImageStat.Stat(strip).stddev[0] > 14:                          # icons, not just the wallpaper
            sys.exit(0)
        time.sleep(.25)
    sys.exit('no panel')
image = screen()
if len(sys.argv) > 2:
    w, h, x, y = map(int, re.fullmatch(r'(\d+)x(\d+)\+(\d+)\+(\d+)', sys.argv[2]).groups())
    image = image.crop((x, y, x + w, y + h))
os.makedirs(os.path.dirname(os.path.abspath(sys.argv[1])), exist_ok=True)
image.save(sys.argv[1], **({'quality': 94, 'subsampling': 0} if sys.argv[1].endswith('.jpg') else {'compress_level': 6}))
print(sys.argv[1], *image.size)
