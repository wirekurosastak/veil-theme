"""The face of the analog clock widget: a disc of dark glass, twelve marks, no numbers."""
from svg import save


def build(path):
    out, x = [], 0

    def fill(css, opacity=1):
        return f'class="ColorScheme-{css}" fill="currentColor" fill-opacity="{opacity}"'

    def part(name, w, h, body):
        nonlocal x
        out.append(f'<g id="{name}" transform="translate({x},0)"><rect width="{w}" height="{h}" fill="#000" fill-opacity="0.001"/>{body}</g>')
        x += w + 10

    marks = ''
    for hour in range(12):
        long = hour % 3 == 0
        w, h = (3, 11) if long else (2, 6)
        marks += f'<rect x="{100 - w / 2}" y="13" width="{w}" height="{h}" rx="{w / 2}" transform="rotate({hour * 30},100,100)" {fill("Text", .92 if long else .45)}/>'
    part('ClockFace', 200, 200, f'<circle cx="100" cy="101" r="99" fill="url(#shade)"/><circle cx="100" cy="100" r="95" {fill("Background", .80)}/>'
         f'<circle cx="100" cy="100" r="95" {fill("ButtonFocus", .05)}/><circle cx="100" cy="100" r="94.5" fill="none" stroke="url(#rim)"/>{marks}')

    # Hands point down. They turn around the middle of their upper end, or around a hint.
    def hand(name, box, thick, length, css, opacity, tail=0):
        middle, pivot = box / 2, box / 2 + tail
        shape = f'<rect x="{middle - thick / 2}" y="{pivot - tail - thick / 2 if tail else pivot - thick / 2}" width="{thick}" height="{length + tail + thick / 2}" rx="{thick / 2}"'
        for suffix, paint in (('Shadow', 'fill="#000" fill-opacity="0.22"'), ('', fill(css, opacity))):
            at = x
            part(name + suffix, box, pivot + length + 2, f'{shape} {paint}/>')
            if tail:
                out.append(f'<rect id="hint-{(name + suffix).lower()}-rotation-center-offset" x="{at + middle - .5}" y="{pivot - .5}" width="1" height="1" fill="#0f0" fill-opacity="0.001"/>')
    hand('HourHand', 8, 6, 46, 'Text', 1)
    hand('MinuteHand', 6, 4, 70, 'Text', .9)
    hand('SecondHand', 6, 1.6, 76, 'ButtonFocus', 1, tail=14)
    part('HandCenterScrew', 12, 12, f'<circle cx="6" cy="6" r="5" {fill("ButtonFocus")}/><circle cx="6" cy="6" r="1.8" {fill("Background")}/>')
    part('Glass', 200, 200, '')
    out.append(f'<rect id="hint-hands-shadow-offset-to-south" x="{x}" width="4" height="2" fill="#0f0"/>')
    css = ''.join(f'.ColorScheme-{n}{{color:{c};stop-color:{c};}}' for n, c in (('Text', '#e8edf4'), ('Background', '#1b222d'), ('ButtonFocus', '#7fb0e0')))
    rim = ''.join(f'<stop offset="{o}" class="ColorScheme-Text" stop-color="currentColor" stop-opacity="{v}"/>' for o, v in ((0, .38), (.5, .14), (1, .18)))
    shade = '<stop offset="0.94" stop-color="#000" stop-opacity="0.30"/><stop offset="1" stop-color="#000" stop-opacity="0"/>'
    svg = (f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="{x + 10}" height="200" viewBox="0 0 {x + 10} 200"><defs><style type="text/css" id="current-color-scheme">{css}</style>'
           f'<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1">{rim}</linearGradient><radialGradient id="shade">{shade}</radialGradient></defs>\n' + '\n'.join(out) + '\n</svg>\n')
    save(path, svg)
