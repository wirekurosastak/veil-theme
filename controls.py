"""Sliders, progress bars, switches, scrollbars and lines: Breeze's shapes, idle parts readable on glass."""
import gzip, re
import xml.etree.ElementTree as ET
from svg import save
SRC='/usr/share/plasma/desktoptheme/default/widgets/'; SVG='http://www.w3.org/2000/svg'; FILL,EDGE,LINE=.20,.30,.22
def setop(e,o):
    st=re.sub(r'(^|;)\s*(fill-)?opacity:[^;]*','',e.get('style') or '').strip(';'); e.attrib.pop('opacity',None); e.attrib.pop('fill-opacity',None)
    e.set('style',(st+';' if st else '')+f'opacity:{o}')
def build(DST):
    for f in ('slider','bar_meter_horizontal','bar_meter_vertical','switch','scrollbar','line'):
        root=ET.fromstring(gzip.open(SRC+f+'.svgz').read()); n=0
        for st in root.iter(f'{{{SVG}}}style'):
            if 'ButtonFocus' not in (st.text or ''): st.text=(st.text or '')+' .ColorScheme-ButtonFocus{color:#7fb0e0;stop-color:#7fb0e0;}'
        for g in root.iter(f'{{{SVG}}}g'):
            i=g.get('id') or ''
            if re.match(r'(groove-highlight|bar-active|active-)',i):      # filled part: solid, bright accent
                for e in g.iter():
                    if e.get('class')=='ColorScheme-Highlight': e.set('class','ColorScheme-ButtonFocus'); setop(e,1)
                continue
            if re.match(r'(horizontal-slider-handle|vertical-slider-handle|handle$)',i):      # light knob
                for e in g.iter():
                    if e.get('class')=='ColorScheme-ButtonBackground': e.set('class','ColorScheme-ButtonText'); setop(e,1); n+=1
                    elif e.get('class')=='ColorScheme-Frame': setop(e,.5); n+=1
                continue
            if not re.match(r'(groove-(?!highlight)|bar-inactive|inactive-|slider-|vertical-line|horizontal-line)',i): continue
            for e in g.iter():
                c=e.get('class')
                if c=='ColorScheme-ButtonBackground': setop(e,0)
                elif c=='ColorScheme-ButtonText': setop(e,FILL if f!='scrollbar' else .5)
                elif c=='ColorScheme-Frame': e.set('class','ColorScheme-ButtonText' if f!='line' else 'ColorScheme-Text'); setop(e,LINE if f=='line' else EDGE)
                else: continue
                n+=1
        save(DST+f+'.svgz',ET.tostring(root,encoding='utf-8',xml_declaration=True))
