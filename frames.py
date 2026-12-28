"""Small frames drawn from scratch: taskbar, list highlights, text fields, buttons, tabs, popup headers, desktop widgets.

Every margin is the same as in Breeze (check.py compares them), so nothing in Plasma moves.
Colours are classes of the active color scheme: the style also works with other schemes and accent colours.
"""
from svg import box, num, save

CURVE = .5523                      # a quarter circle drawn as a Bezier curve
MIDDLE = 32                        # length of the stretched parts
FALLBACK = {                       # only seen where Plasma does not insert the user's own colours
    'Text': '#e8edf4', 'Highlight': '#7fb0e0', 'ButtonFocus': '#7fb0e0', 'NeutralText': '#e3ab6e',
    'Background': '#1b222d', 'ViewBackground': '#141922',
}
CORNERS = {'topleft': (0, 0), 'topright': (1, 0), 'bottomleft': (0, 1), 'bottomright': (1, 1)}


class Sheet:
    """One SVG file with any number of nine-part frames."""

    def __init__(self):
        self.parts, self.gradients, self.x, self.stretch = [], {}, 0, False

    # -- colours: (class, opacity) or (class, (opacity at the top, opacity at the bottom))
    def fill(self, colour, row='middle', height=MIDDLE):
        css, opacity = colour
        if not isinstance(opacity, tuple):
            return f'class="ColorScheme-{css}" fill="currentColor" fill-opacity="{opacity}"'
        self.stretch = True
        top, bottom = opacity
        if row != 'middle':
            return self.fill((css, top if row == 'top' else bottom))
        name = f'g{len(self.gradients)}'
        stops = ''.join(f'<stop offset="{o}" class="ColorScheme-{css}" stop-color="currentColor" stop-opacity="{v}"/>' for o, v in ((0, top), (1, bottom)))
        self.gradients[name] = f'<linearGradient id="{name}" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="{height}">{stops}</linearGradient>'
        return f'fill="url(#{name})"'

    def path(self, d, colour, row='middle'):
        return f'<path d="{d}" {self.fill(colour, row)}/>'

    def tile(self, name, w, h, body):
        self.parts.append(f'<g id="{name}" transform="translate({self.x},0)"><path d="{box(0, 0, w, h)}" fill="none"/>{body}</g>')
        self.x += w + 4

    def tiles(self, prefix, corner, body):
        cw, ch = corner
        pre = prefix + '-' if prefix else ''
        for name in ('topleft', 'top', 'topright', 'left', 'center', 'right', 'bottomleft', 'bottom', 'bottomright'):
            w = cw if name.endswith(('left', 'right')) else MIDDLE
            h = ch if name.startswith(('top', 'bottom')) else MIDDLE
            self.tile(pre + name, w, h, body.get(name, ''))

    def hint(self, name, w=4, h=4):
        self.parts.append(f'<rect id="{name}" x="{self.x}" y="0" width="{w}" height="{h}" fill="#f0f"/>')
        self.x += w + 4

    def sizes(self, prefix, kind, left, top, right, bottom):
        pre = prefix + '-' if prefix else ''
        for side, size in (('left', left), ('top', top), ('right', right), ('bottom', bottom)):
            size = size or .001    # KSvg ignores a hint without any size and takes the corner size instead
            self.hint(f'{pre}hint-{side}-{kind}', *((size, 4) if side in ('left', 'right') else (4, size)))

    # -- frames
    def frame(self, prefix, corner=(10, 10), inset=(0, 0), radius=8, fill=(), border=None, line=None, margins=(4, 4, 4, 4),
              edge='bottom', border_width=1, gap=2, thick=3, share=0, insets=0, shadow=0):
        """fill: list of colours. border: one colour. line: colour of the indicator on the given edge.
        share: draw the line only this long, as a part of the width, in the middle."""
        cw, ch = corner
        ix, iy = inset
        W = MIDDLE
        body = {name: '' for name in (*CORNERS, 'top', 'bottom', 'left', 'right', 'center')}

        def arc(offset, flip_x, flip_y):
            x, y, r = ix + offset, iy + offset, radius - offset
            points = ((x, ch), (x, y + r), (x, y + r - r * CURVE), (x + r - r * CURVE, y), (x + r, y), (cw, y), (cw, ch))
            return [num(cw - px if flip_x else px, ch - py if flip_y else py) for px, py in points]

        def row(name):
            return 'top' if name.startswith('top') else 'bottom' if name.startswith('bottom') else 'middle'

        def put(name, d, colour):
            body[name] += self.path(d, colour, row(name))

        if shadow:                 # soft ring that fills the inset area around desktop widgets
            for step in range(ix):
                self._shadow_ring(body, corner, inset, radius, step, shadow * ((step + 1) / ix) ** 2 / ix * 2.2)
        for colour in fill:
            for name, flip in CORNERS.items():
                a = arc(0, *flip)
                put(name, f'M {a[0]} L {a[1]} C {a[2]} {a[3]} {a[4]} L {a[5]} L {a[6]} Z', colour)
            put('top', box(0, iy, W, ch - iy), colour)
            put('bottom', box(0, 0, W, ch - iy), colour)
            put('left', box(ix, 0, cw - ix, W), colour)
            put('right', box(0, 0, cw - ix, W), colour)
            put('center', box(0, 0, W, W), colour)
        if border:
            bw = border_width
            for name, flip in CORNERS.items():
                a, b = arc(0, *flip), arc(bw, *flip)
                put(name, f'M {a[0]} L {a[1]} C {a[2]} {a[3]} {a[4]} L {a[5]} L {b[5]} L {b[4]} C {b[3]} {b[2]} {b[1]} L {b[0]} Z', border)
            put('top', box(0, iy, W, bw), border)
            put('bottom', box(0, ch - iy - bw, W, bw), border)
            put('left', box(ix, 0, bw, W), border)
            put('right', box(cw - ix - bw, 0, bw, W), border)
        if line and share:
            self.stretch = True
            a, b, cap = W * (1 - share) / 2, W * (1 + share) / 2, 1          # the caps grow with the stretched line
            if edge in ('bottom', 'top'):
                y = ch - gap - thick if edge == 'bottom' else gap
                put(edge, f'M {num(a + cap, y)} H {num(b - cap)} A {cap},{thick / 2} 0 0 1 {num(b - cap, y + thick)} H {num(a + cap)} A {cap},{thick / 2} 0 0 1 {num(a + cap, y)} Z', line)
            else:
                x = cw - gap - thick if edge == 'right' else gap
                put(edge, f'M {num(x, a + cap)} A {thick / 2},{cap} 0 0 1 {num(x + thick, a + cap)} V {num(b - cap)} A {thick / 2},{cap} 0 0 1 {num(x, b - cap)} Z', line)
        elif line:
            r = thick / 2
            if edge in ('bottom', 'top'):
                y = ch - gap - thick if edge == 'bottom' else gap
                put(edge, box(0, y, W, thick), line)
                put(edge + 'left', f'M {cw},{num(y)} A {r},{r} 0 0 0 {cw},{num(y + thick)} Z', line)
                put(edge + 'right', f'M 0,{num(y)} A {r},{r} 0 0 1 0,{num(y + thick)} Z', line)
            else:
                x = cw - gap - thick if edge == 'right' else gap
                put(edge, box(x, 0, thick, W), line)
                put('top' + edge, f'M {num(x)},{ch} A {r},{r} 0 0 1 {num(x + thick)},{ch} Z', line)
                put('bottom' + edge, f'M {num(x)},0 A {r},{r} 0 0 0 {num(x + thick)},0 Z', line)
        self.tiles(prefix, corner, body)
        if insets:
            self.sizes(prefix, 'inset', *[insets] * 4)
        self.sizes(prefix, 'margin', *margins)

    def _shadow_ring(self, body, corner, inset, radius, step, opacity):
        (cw, ch), (ix, iy), W, r, k = corner, inset, MIDDLE, radius + inset[0] - step, CURVE
        ink = f'fill="#000" fill-opacity="{opacity:.4f}"'
        for name, (flip_x, flip_y) in CORNERS.items():
            def p(x, y):
                return num(cw - x if flip_x else x, ch - y if flip_y else y)
            body[name] += (f'<path d="M {p(step, ch)} L {p(step, step + r)} C {p(step, step + r - r * k)} {p(step + r - r * k, step)} {p(step + r, step)} L {p(cw, step)} '
                           f'L {p(cw, iy)} L {p(ix + radius, iy)} C {p(ix + radius - radius * k, iy)} {p(ix, iy + radius - radius * k)} {p(ix, iy + radius)} L {p(ix, ch)} Z" {ink}/>')
        for name, d in (('top', box(0, step, W, iy - step)), ('bottom', box(0, ch - iy, W, iy - step)), ('left', box(step, 0, ix - step, W)), ('right', box(cw - ix, 0, ix - step, W))):
            body[name] += f'<path d="{d}" {ink}/>'

    def band(self, prefix, R, fill, line, header):
        """Header or footer of a popup. Follows the round corners of the glass, leaves its lit edge free, one hairline towards the content."""
        r, W, k = R - 1, MIDDLE, CURVE
        body = {}
        for name, (right, bottom) in CORNERS.items():
            def p(x, y):
                return num(R - x if right else x, R - y if bottom else y)
            if header != bool(bottom):      # the outer, rounded side
                body[name] = self.path(f'M {p(1, R)} C {p(1, 1 + r - r * k)} {p(1 + r - r * k, 1)} {p(R, 1)} L {p(R, R)} Z', fill)
            else:
                body[name] = self.path(f'M {p(1, R)} L {p(1, 0)} L {p(R, 0)} L {p(R, R)} Z', fill) + self.path(f'M {p(1, 0)} L {p(R, 0)} L {p(R, 1)} L {p(1, 1)} Z', line)
        body['left'], body['right'], body['center'] = self.path(box(1, 0, R - 1, W), fill), self.path(box(0, 0, R - 1, W), fill), self.path(box(0, 0, W, W), fill)
        if header:
            body['top'], body['bottom'] = self.path(box(0, 1, W, R - 1), fill), self.path(box(0, 0, W, R), fill) + self.path(box(0, R - 1, W, 1), line)
        else:
            body['top'], body['bottom'] = self.path(box(0, 0, W, R), fill) + self.path(box(0, 0, W, 1), line), self.path(box(0, 0, W, R - 1), fill)
        self.tiles(prefix, (R, R), body)

    def save(self, path):
        if self.stretch:
            self.hint('hint-stretch-borders')
        css = ''.join(f'.ColorScheme-{n}{{color:{c};stop-color:{c};}}' for n, c in FALLBACK.items())
        svg = (f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="{self.x}" height="60" viewBox="0 0 {self.x} 60">'
               f'<defs><style type="text/css" id="current-color-scheme">{css}</style>{"".join(self.gradients.values())}</defs>\n' + '\n'.join(self.parts) + '\n</svg>\n')
        save(path, svg)


TEXT, ACCENT, WARNING, GLASS, FIELD = 'Text', 'ButtonFocus', 'NeutralText', 'Background', 'ViewBackground'
CLEAR = (0, 0, 0, 0)


def taskbar():
    """No box behind the icons: a short line marks a running app, a longer one the active app. The dock widget lifts the hovered icon."""
    s = Sheet()
    for place, edge in (('', 'bottom'), ('north-', 'top'), ('west-', 'left'), ('east-', 'right')):
        upright = edge in ('left', 'right')

        def task(name, half=20, margins=(4, 3, 4, 3), **colours):
            s.frame(place + name, corner=(14, half) if upright else (half, 14), inset=(3, 3), radius=9, edge=edge, margins=margins, **colours)
        task('normal', line=(TEXT, .5), margins=(4, 4, 4, 4))
        task('normal-hover', line=(TEXT, .75))
        task('minimized', line=(TEXT, .24))
        task('minimized-hover', line=(TEXT, .42))
        task('focus', 15, line=(ACCENT, 1))
        task('focus-hover', 15, line=(ACCENT, 1))
        task('hover')
        task('launcher-hover')
        task('attention', 15, fill=[(WARNING, .24)], border=(WARNING, .38), line=(WARNING, 1))
        task('attention-hover', 15, fill=[(WARNING, .32)], border=(WARNING, .45), line=(WARNING, 1))
        # Plasma makes this one as narrow as the progress, so its corners must be small: wide ones slide over each other
        s.frame(place + 'progress', corner=(3, 6), inset=(0, 3), radius=3, margins=(4, 3, 4, 3), fill=[(ACCENT, .30)])
    # several windows: nothing here, the dock widget writes their number on the icon
    for name in ('bottom', 'top', 'left', 'right'):
        s.tile('group-expander-' + name, 4, 4, '')
    return s


def view_items():
    s = Sheet()
    m = (5, 5, 5, 5)
    s.frame('normal', margins=m)
    s.frame('hover', fill=[(ACCENT, .19)], border=(ACCENT, .20), margins=m)
    s.frame('selected', fill=[(ACCENT, .24)], border=(ACCENT, .34), margins=m)
    s.frame('selected+hover', fill=[(ACCENT, .30)], border=(ACCENT, .44), margins=m)
    return s


def list_items():
    s = Sheet()
    s.frame('normal', margins=(6, 6, 6, 6))
    s.frame('hover', fill=[(ACCENT, .15)], margins=(2, 2, 2, 2))
    s.frame('pressed', fill=[(ACCENT, .24)], border=(ACCENT, .32), margins=(6, 6, 6, 6))
    s.frame('section', margins=(6, 6, 6, 6))
    return s


def text_fields():
    s = Sheet()
    s.frame('base', fill=[(FIELD, .45)], border=(TEXT, .16), margins=(6, 6, 6, 6))
    s.frame('hover', border=(ACCENT, .6), margins=CLEAR)
    s.frame('focus', border=(ACCENT, .95), margins=CLEAR)
    s.frame('focusframe', corner=(12, 12), radius=10, border=(ACCENT, .28), border_width=2, margins=(2, 2, 2, 2))
    s.hint('hint-focus-over-base')
    return s


def buttons():
    s = Sheet()
    s.frame('normal', fill=[(TEXT, (.13, .09))], border=(TEXT, (.20, .12)), margins=(6, 6, 6, 6))
    s.frame('mask-normal', fill=[(TEXT, 1)], margins=(6, 6, 6, 6))
    s.frame('hover', fill=[(TEXT, .06)], border=(ACCENT, .6), margins=CLEAR)
    s.frame('pressed', fill=[(ACCENT, .34)], border=(ACCENT, .6), margins=(6, 6, 6, 6))
    s.frame('focus', corner=(12, 12), radius=10, border=(ACCENT, .4), border_width=2, margins=(2, 2, 2, 2))
    s.frame('shadow', corner=(11, 11), margins=(3, 3, 3, 3))
    s.frame('toolbutton-hover', fill=[(TEXT, .12)], margins=(4, 4, 4, 4))
    s.frame('toolbutton-pressed', fill=[(TEXT, .19)], margins=(4, 4, 4, 4))
    s.frame('toolbutton-focus', corner=(12, 12), radius=10, border=(ACCENT, .4), border_width=2, margins=(2, 2, 2, 2))
    return s


def tabs():
    """The open tab, and on the panel the widget whose popup is open: a short line in the middle, like the one of the active app."""
    s = Sheet()
    for name, edge, margins in (('north', 'bottom', (6, 10, 6, 10)), ('south', 'bottom', (6, 10, 6, 10)), ('west', 'left', (4, 6, 8, 6)), ('east', 'right', (8, 6, 4, 6))):
        s.frame(name + '-active-tab', corner=(2, 12) if edge == 'bottom' else (12, 2), radius=0, line=(ACCENT, 1), share=.46, edge=edge, gap=0 if name == 'north' else 2, margins=margins)
    return s


def popup_bands(R):
    """Plasma draws popup headers and footers only when the theme that brings the popup background brings these too."""
    s = Sheet()
    s.band('header', R, fill=(TEXT, .035), line=(TEXT, .11), header=True)
    s.band('footer', R, fill=(TEXT, .035), line=(TEXT, .11), header=False)
    s.sizes('header', 'margin', 6, 6, 6, 6)
    s.sizes('footer', 'margin', 6, 6, 6, 6)
    return s


def group_frames():
    s = Sheet()
    s.frame('plain', border=(TEXT, .15), margins=(6, 6, 6, 6))
    s.frame('raised', fill=[(TEXT, .05)], border=(TEXT, .15), margins=(6, 6, 6, 8))
    s.frame('sunken', fill=[(FIELD, .35)], border=(TEXT, .12), margins=(6, 6, 6, 6))
    return s


def menu_bar():
    s = Sheet()
    m = (8, 8, 8, 8)
    s.frame('normal', margins=m)
    s.frame('hover', corner=(8, 8), radius=6, fill=[(TEXT, .12)], margins=m)
    s.frame('pressed', corner=(8, 8), radius=6, fill=[(ACCENT, .30)], border=(ACCENT, .34), margins=m)
    return s


def pager():
    s = Sheet()
    m = (1, 1, 1, 1)
    s.frame('normal', corner=(6, 6), radius=4, fill=[(TEXT, .08)], border=(TEXT, .20), margins=m)
    s.frame('hover', corner=(6, 6), radius=4, fill=[(ACCENT, .18)], border=(ACCENT, .45), margins=m)
    s.frame('active', corner=(6, 6), radius=4, fill=[(ACCENT, .30)], border=(ACCENT, .85), margins=m)
    return s


def snap_outline():
    """Where a dragged window will land, and widgets that ask for a see-through background."""
    s = Sheet()
    s.frame('', corner=(14, 14), radius=12, fill=[(GLASS, .42), (ACCENT, .16)], border=(ACCENT, .60), margins=(6, 6, 6, 6))
    s.sizes('', 'inset', 0, 0, 0, 0)
    s.frame('shadow', corner=(14, 14), margins=(6, 6, 6, 6), insets=6)      # none: the outline is flat
    return s


def desktop_widgets(tint_plain, tint, wash, rim):
    """The same glass as the popups. 'blurred' is used when the graphics card draws the desktop."""
    common = dict(margins=(14, 14, 14, 14), insets=8, corner=(22, 22), inset=(8, 8), radius=12)
    edge = (TEXT, (rim[0], rim[2]))
    plain = Sheet()
    plain.frame('', fill=[(GLASS, tint_plain), (ACCENT, wash)], border=edge, shadow=.30, **common)
    plain.frame('shadow', shadow=.30, **common)
    clear = Sheet()
    clear.frame('', fill=[(GLASS, tint_plain), (ACCENT, wash)], border=edge, shadow=.30, **common)
    clear.frame('shadow', shadow=.30, **common)
    clear.frame('blurred', fill=[(GLASS, tint), (ACCENT, wash)], border=edge, shadow=.30, **common)
    clear.frame('blurred-mask', fill=[(TEXT, 1)], **common)
    return plain, clear


def build(widgets, glass, R=12):
    for name, sheet in (('tasks', taskbar()), ('viewitem', view_items()), ('listitem', list_items()), ('lineedit', text_fields()), ('button', buttons()),
                        ('tabbar', tabs()), ('plasmoidheading', popup_bands(R)), ('frame', group_frames()), ('menubaritem', menu_bar()), ('pager', pager()),
                        ('translucentbackground', snap_outline())):
        sheet.save(f'{widgets}{name}.svgz')
    plain, clear = desktop_widgets(glass.TINT_PLAIN, glass.TINT, glass.WASH, glass.RIM)
    plain.save(widgets + 'background.svgz')
    clear.save(widgets.replace('widgets/', 'translucent/widgets/') + 'background.svgz')
