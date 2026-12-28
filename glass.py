"""The glass of the panel, the popups and the tooltips. One recipe everywhere, drawn over Breeze's frame structure.

The tint is a matter of taste: clear glass was preferred to the darker one of 2.3 (.78, .72), which kept 4.5:1 text contrast
even over a white window. This one keeps it up to a medium gray, over white it is 2.8:1. KWin only blurs what is behind,
it does not darken it. check.py measures this with the numbers below.
"""
import gzip
import xml.etree.ElementTree as ET
from svg import box, num, save

SVG = 'http://www.w3.org/2000/svg'
NS = f'{{{SVG}}}'
CURVE = .5523                      # a quarter circle drawn as a Bezier curve

# Every value goes from the top of the surface to the bottom.
TINT = (.58, .52)                  # background colour over the blur
TINT_PLAIN = (.92, .90)            # the same when the compositor cannot blur
TINT_SOLID = (1, 1)
WASH = .10                         # a thin layer of the accent colour: slate blue instead of black
SHEEN = (.09, .045, 0, 0)           # white light from above: top edge, below the corner, end of the middle, bottom
RIM = (.34, .24, .10, .15)         # the lit edge of the glass, one pixel wide
SHADOW_DEEP = dict(reach=30, drop=7, strength=.32)
SHADOW_LOW = dict(reach=18, drop=4, strength=.26)


def add(parent, tag, **attributes):
    return ET.SubElement(parent, NS + tag, {k.replace('_', '-'): str(v) for k, v in attributes.items()})


def soft_shadow(ids, defs, R, reach, drop, strength, under=6):
    """Replaces Breeze's 10 px shadow. Nothing is drawn under the glass itself."""
    side = reach - drop
    total = R + reach
    q = R * CURVE

    def stops(gradient, start, span):
        for k in range(9):
            u = k / 8
            add(gradient, 'stop', offset=f'{start + u * span:.4f}', style=f'stop-color:#000;stop-opacity:{strength * (1 - u) ** 1.9:.4f}')

    def linear(name, a, b, axis):
        ends = {'x1': 0, 'x2': 0, 'y1': 0, 'y2': 0, axis + '1': a, axis + '2': b}
        stops(add(defs, 'linearGradient', id=name, gradientUnits='userSpaceOnUse', **ends), 0, 1)

    def radial(name, cy):
        r = R + side
        stops(add(defs, 'radialGradient', id=name, gradientUnits='userSpaceOnUse', cx=0, cy=cy, fx=0, fy=cy, r=r), (R - under) / r, (side + under) / r)

    # the local axes point outwards from the inner corner of each tile
    linear('glass-sh-side', R - under, R + side, 'x')
    linear('glass-sh-bottom', R - under + drop, R + reach, 'y')
    linear('glass-sh-top', R - under - drop, R + side - drop, 'y')
    radial('glass-sh-cb', drop)
    radial('glass-sh-ct', -drop)
    corner = f'M {R},0 C {R},{q:.3f} {q:.3f},{R} 0,{R} V {total} H {total} V 0 Z'
    tiles = {
        'bottomright': ((1, 1), corner, 'cb'), 'bottomleft': ((-1, 1), corner, 'cb'),
        'topright': ((1, -1), corner, 'ct'), 'topleft': ((-1, -1), corner, 'ct'),
        'right': ((1, 1), f'M {R},0 H {total} V 32 H {R} Z', 'side'), 'left': ((-1, 1), f'M {R},0 H {total} V 32 H {R} Z', 'side'),
        'bottom': ((1, 1), f'M 0,{R} V {total} H 32 V {R} Z', 'bottom'), 'top': ((1, -1), f'M 0,{R} V {total} H 32 V {R} Z', 'top'),
    }
    for name, ((sx, sy), d, gradient) in tiles.items():
        tile = ids['shadow-' + name]
        for child in list(tile):
            tile.remove(child)
        tile.set('transform', f'matrix({sx},0,0,{sy},{300 if sx > 0 else 300 + total},{0 if sy > 0 else total})')
        w, h = {'left': (total, 32), 'right': (total, 32), 'top': (32, total), 'bottom': (32, total)}.get(name, (total, total))
        add(tile, 'path', d=f'M 0,0 H {w} V {h} H 0 Z', style='fill:#000;fill-opacity:0.001')
        add(tile, 'path', d=d, style=f'fill:url(#glass-sh-{gradient})')
    for edge in ('top', 'bottom', 'left', 'right'):
        for kind in ('margin', 'inset'):
            hint = ids.get(f'shadow-hint-{edge}-{kind}')
            if hint is not None:
                hint.set('height' if edge in ('top', 'bottom') else 'width', str(reach))


def paint(source, target, R, tint, shadow=None):
    """Fills Breeze's frame (already resized to corner radius R by panelshape.py) with glass."""
    root = ET.fromstring(gzip.open(source).read())
    ids = {e.get('id'): e for e in root.iter() if e.get('id')}
    defs = root.find(NS + 'defs')
    q = R * CURVE
    inner = (R - 1) * CURVE

    def gradient(name, height, top, bottom, colour, css=None):
        g = add(defs, 'linearGradient', id=name, gradientUnits='userSpaceOnUse', x1=0, y1=0, x2=0, y2=height)
        for offset, opacity in ((0, top), (1, bottom)):
            s = add(g, 'stop', offset=offset, style=f'stop-color:{colour};stop-opacity:{opacity:.3f}')
            if css:
                s.set('class', 'ColorScheme-' + css)

    rows = (('t', R, tint[0], tint[0]), ('m', 32, tint[0], tint[1]), ('b', R, tint[1], tint[1]))
    for k, (row, height, top, bottom) in enumerate(rows):
        gradient(f'glass-tint-{row}', height, top, bottom, 'currentColor', 'Background')
        gradient(f'glass-sheen-{row}', height, SHEEN[k], SHEEN[k + 1], '#ffffff')
        gradient(f'glass-rim-{row}', height, RIM[k], RIM[k + 1], 'currentColor', 'Text')

    def corner(flip_x, flip_y):
        def p(x, y):
            return num(R - x if flip_x else x, R - y if flip_y else y)
        arc = f'M {p(0, R)} C {p(0, R - q)} {p(R - q, 0)} {p(R, 0)}'
        return f'{arc} L {p(R, R)} Z', f'{arc} L {p(R, 1)} C {p(R - inner, 1)} {p(1, R - inner)} {p(1, R)} Z'

    tiles = {
        'topleft': ('t', *corner(0, 0)), 'topright': ('t', *corner(1, 0)), 'bottomleft': ('b', *corner(0, 1)), 'bottomright': ('b', *corner(1, 1)),
        'top': ('t', box(0, 0, 32, R), 'M 0,0 H 32 V 1 H 0 Z'), 'bottom': ('b', box(0, 0, 32, R), f'M 0,{R - 1} H 32 V {R} H 0 Z'),
        'left': ('m', box(0, 0, R, 32), 'M 0,0 H 1 V 32 H 0 Z'), 'right': ('m', box(0, 0, R, 32), f'M {R - 1},0 H {R} V 32 H {R - 1} Z'),
        'center': ('m', box(0, 0, 32, 32), None),
    }
    for name, (row, shape, ring) in tiles.items():
        tile = ids[name]
        for child in list(tile):
            tile.remove(child)
        add(tile, 'path', d=shape, style=f'fill:url(#glass-tint-{row})')
        add(tile, 'path', d=shape, style=f'fill:currentColor;fill-opacity:{WASH}', **{'class': 'ColorScheme-ButtonFocus'})
        add(tile, 'path', d=shape, style=f'fill:url(#glass-sheen-{row})')
        if ring:
            add(tile, 'path', d=ring, style=f'fill:url(#glass-rim-{row})')
    # Breeze's own style sheet does not list every class used above
    for css in root.iter(NS + 'style'):
        css.text = (css.text or '') + ' .ColorScheme-ButtonFocus{color:#7fb0e0;stop-color:#7fb0e0;}'
        for name, colour in (('Text', '#e8edf4'), ('Background', '#1b222d')):
            if f'.ColorScheme-{name}' not in css.text:
                css.text += f' .ColorScheme-{name}{{color:{colour};stop-color:{colour};}}'
    if shadow:
        soft_shadow(ids, defs, R, **shadow)
    for parent in list(root.iter()):
        for child in list(parent):
            if child.get('id') in ('hint-tile-center', 'hint-stretch-borders'):
                parent.remove(child)
    add(root, 'rect', id='hint-stretch-borders', width=5, height=5, style='fill:#ff6600')
    save(target, ET.tostring(root, encoding='utf-8', xml_declaration=True))


def composite(behind, tint, sheen, background, accent):
    """The colour of the glass over a flat colour, for the readability check."""
    def over(below, above, opacity):
        return tuple(b * (1 - opacity) + a * opacity for b, a in zip(below, above))
    return over(over(over(behind, background, tint), accent, WASH), (255, 255, 255), sheen)
