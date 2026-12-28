"""Veil color scheme, made from Breeze Dark: slate blue neutrals taken from the wallpaper, one ice blue accent."""
import re
SRC='/usr/share/color-schemes/BreezeDark.colors'; h=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4)); R=lambda s:','.join(map(str,h(s)))
BG={'Button':('2a3341','33506f'),'Complementary':('151b24','33506f'),'Header':('202835','1b222d'),'Header][Inactive':('1b222d','202835'),'Selection':('4f82b5','33506f'),'Tooltip':('232c39','1b222d'),'View':('141922','19202a'),'Window':('1b222d','202835')}
FG={'ForegroundNormal':'e8edf4','ForegroundInactive':'9aa7b8','ForegroundActive':'8fbdea','ForegroundLink':'82b6ec','ForegroundVisited':'b3a3e0','ForegroundNegative':'e57f86','ForegroundNeutral':'e3ab6e','ForegroundPositive':'78c49b','DecorationFocus':'7fb0e0','DecorationHover':'7fb0e0'}
SEL={'ForegroundNormal':'ffffff','ForegroundActive':'ffffff','ForegroundInactive':'d3deea','ForegroundLink':'ffe0b0','ForegroundNegative':'ffd0d3','ForegroundNeutral':'ffe0b8','ForegroundPositive':'c8f0d9'}
def lum(c): return sum(k*((x/255/12.92) if x/255<=.03928 else ((x/255+.055)/1.055)**2.4) for k,x in zip((.2126,.7152,.0722),h(c)))
def ratio(a,b): a,b=sorted((lum(a),lum(b)),reverse=True); return (a+.05)/(b+.05)
def build(dst):
    out=[]; sec=''
    for l in open(SRC,encoding='utf-8'):
        l=l.rstrip('\n')
        if re.match(r'Name\[',l): continue
        if m:=re.match(r'\[(.*)\]$',l): sec=m[1]
        k=l.split('=')[0]; g=sec[7:] if sec.startswith('Colors:') else None
        if g in BG and '=' in l:
            v=BG[g][0] if k=='BackgroundNormal' else BG[g][1] if k=='BackgroundAlternate' else (SEL.get(k) if g=='Selection' and k in SEL else FG.get(k)); l=f'{k}={R(v)}'
        elif sec=='WM' and '=' in l: l=f"{k}={R({'activeBackground':'202835','inactiveBackground':'1b222d','activeForeground':'e8edf4','activeBlend':'e8edf4'}.get(k,'9aa7b8'))}"
        elif sec=='General' and k in('ColorScheme','Name'): l=f'{k}=Veil'
        out.append(l)
    open(dst,'w',encoding='utf-8').write('\n'.join(out)+'\n')
if __name__=='__main__':
    for g,(b,_) in BG.items(): print(f'{g:18}',' '.join(f"{k[10:] if k[0]=='F' else k}:{ratio((SEL.get(k,v) if g=='Selection' else v),b):.1f}" for k,v in FG.items() if k in('ForegroundNormal','ForegroundInactive','ForegroundLink','ForegroundNegative','ForegroundNeutral')))
