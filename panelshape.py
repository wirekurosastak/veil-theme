"""Breeze's panel background with bigger corners: body, blur mask and shadow are resized together."""
import gzip
import xml.etree.ElementTree as ET
from svg import save
SRC = '/usr/share/plasma/desktoptheme/default'
NS = {'': 'http://www.w3.org/2000/svg', 'xlink': 'http://www.w3.org/1999/xlink',
      'inkscape': 'http://www.inkscape.org/namespaces/inkscape', 'sodipodi': 'http://sodipodi.sourceforge.net/DTD/sodipodi-0.dtd'}
for k, v in NS.items(): ET.register_namespace(k, v)
NT = '{%s}nodetypes' % NS['sodipodi']

def convert(rel, dst, R):
    d = R - 6; T = R + 10; c = round(R * (1 - 0.5523), 3); q = round(R * 0.5523, 3)
    root = ET.fromstring(gzip.open(f'{SRC}/{rel}').read())
    ids = {e.get('id'): e for e in root.iter() if e.get('id')}
    def put(i, optional=False, **a):
        if i not in ids:
            if optional: return
            raise SystemExit(f'{rel}: missing {i}')
        ids[i].attrib.pop(NT, None)
        for k, v in a.items(): ids[i].set(k, str(v))
    def move(i, x, y, sx=1, sy=1): put(i, transform=f'matrix({sx},0,0,{sy},{x},{y})')
    root.set('width', str(157 + 6*d)); root.set('height', str(64 + 2*d))
    root.set('viewBox', f'0 0 {157 + 6*d} {64 + 2*d}')
    # panel body: corners, edges, centre
    for i, x, y in (('topleft', 0, 10), ('top', R, 10), ('topright', R+32, 10), ('left', 0, T), ('center', R, T),
                    ('right', R+32, T), ('bottomleft', 0, T+32), ('bottom', R, T+32), ('bottomright', R+32, T+32)):
        move(i, x, y)
    put('rect4152', height=R); put('rect4148', height=R); put('rect4144', width=R); put('rect4140', width=R)
    put('path1671', True, d=f'M 0,{R-1} V {R} H 32 V {R-1} Z')
    put('path1902', True, d=f'M {R-1},32 H {R} V 0 H {R-1} Z')
    put('path3115', d=f'M 0,{R} H {R} V 0 C {c},0 0,{c} 0,{R} Z')
    put('path3118', d=f'M 0,0 V {R} H {R} C {R},{c} {q},0 0,0 Z')
    put('path3124', d=f'M {R},{R} V 0 H 0 C 0,{q} {c},{R} {R},{R} Z')
    put('path3121', d=f'M 0,{R} V 0 H {R} C {R},{q} {q},{R} 0,{R} Z')
    # blur mask, corners 1px smaller like in Breeze
    m = 113 + 4*d; r = R - 1; mq = round(r * 0.5523, 3)
    put('mask-top', x=m+R, y=10, width=32, height=R); put('mask-center', x=m+R, y=T)
    put('mask-bottom', x=m+R, y=T+32, width=32, height=R); ids['mask-bottom'].attrib.pop('transform', None)
    put('mask-left', x=m, y=T, width=R); put('mask-right', x=m+R+32, y=T, width=R)
    for i, x, y, sx, sy in (('topleft', m+R, T, -1, -1), ('topright', m+R+32, T, 1, -1),
                            ('bottomright', m+R+32, T+32, 1, 1), ('bottomleft', m+R, T+32, -1, 1)):
        P = lambda a, b: f'{x+sx*a:g},{y+sy*b:g}'
        put('mask-'+i, d=f'M {P(r,0)} L {P(R,0)} L {P(0,0)} L {P(0,R)} L {P(0,r)} C {P(mq,r)} {P(r,mq)} {P(r,0)} Z')
    # shadow: same 10px reach and 2px drop, wrapped around the bigger corner
    s = 47 + 2*d
    put('path838', True, d=f'M {s+10},{T} h {2*R+32} v 32 h -{2*R+32} Z')
    move('shadow-center', s+T, T); move('shadow-top', s+T, 0); move('shadow-bottom', s+T, T+32)
    move('shadow-left', s, T); move('shadow-right', s+T+32, T)
    move('shadow-topleft', s+T, T, -1, -1); move('shadow-topright', s+T+32, T, 1, -1)
    move('shadow-bottomleft', s+T, T+32, -1, 1); move('shadow-bottomright', s+T+32, T+32)
    put('rect1546', height=R); put('rect1546-6', height=R); put('rect1546-3-7', width=R); put('rect1546-3', width=R)
    put('sb', y=R); put('sr', x=R)
    put('linearGradient1734', y1=6+d, y2=16+d); put('linearGradient8667', x1=4+d, x2=14+d)
    for i in ('path95', 'path95-1', 'path95-4', 'path95-4-2'): put(i, d=f'M 0,{R} V 0 H {R} C {R},{q} {q},{R} 0,{R} Z')
    for i in ('path2368', 'path2368-0', 'path2368-7', 'path2368-7-5'):
        put(i, d=f'M {R},0 C {R},{q} {q},{R} 0,{R} V {T} H {T} V 0 Z')
    for i, cy in (('radialGradient3268', 2), ('radialGradient3268-4', 2), ('radialGradient3268-6', -2), ('radialGradient3268-6-6', -2)):
        put(i, cx=0, fx=0, cy=cy, fy=cy, r=14+d); ids[i].attrib.pop('gradientTransform', None)
    for st in list(ids['shadow-corner'])[1:]:
        st.set('offset', f"{(14*float(st.get('offset')) + d) / (14 + d):.6f}")
    save(dst, ET.tostring(root, encoding='utf-8', xml_declaration=True))
