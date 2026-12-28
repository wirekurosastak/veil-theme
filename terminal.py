"""Konsole: color scheme and profile that match Veil."""
import os
from colors import h, ratio
BG,FG='141922','dde5ef'
C=[('1f2835','71839b'),('e57f86','f09aa0'),('78c49b','95d8b3'),('e3c07e','f0d39b'),('7fb0e0','9cc6f0'),('b3a3e0','c8bbee'),('74c3cf','93d7e1'),('c3cedb','f2f6fb')]
rgb=lambda c:','.join(map(str,h(c)))
def build(dst):
    os.makedirs(dst,exist_ok=True); o=[]
    def sec(n,c): o.append(f'[{n}]\nColor={rgb(c)}\n')
    sec('Background',BG); sec('BackgroundFaint',BG); sec('BackgroundIntense','1b222d')
    for i,(n,b) in enumerate(C): sec(f'Color{i}',n); sec(f'Color{i}Faint',n); sec(f'Color{i}Intense',b)
    sec('Foreground',FG); sec('ForegroundFaint','9aa7b8'); sec('ForegroundIntense','ffffff')
    o.append('[General]\nBlur=true\nColorRandomization=false\nDescription=Veil\nOpacity=0.86\nWallpaper=\n')
    open(dst+'Veil.colorscheme','w').write('\n'.join(o))
    open(dst+'Veil.profile','w').write('[Appearance]\nColorScheme=Veil\nLineSpacing=2\n\n[Cursor Options]\nCursorShape=1\n\n[General]\nName=Veil\nParent=FALLBACK/\nTerminalMargin=12\n')
if __name__=='__main__':
    print('contrast on background:',' '.join(f'{i}:{ratio(n,BG):.1f}/{ratio(b,BG):.1f}' for i,(n,b) in enumerate(C)),f'text:{ratio(FG,BG):.1f}')
