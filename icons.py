"""App icons in the shapes of the Ant icon set, in calmer colors. Everything else is Breeze.

Ant (EliverLara, GPL-3.0) took most of these from deepin-icon-theme (Deepin Technology, GPL-3.0-or-later): see CREDITS.md.
"""
import os, re

ANT = os.path.expanduser('~/.local/share/icons/Ant-Dark/apps/scalable/')
# our name: (Ant's name, colours to replace, other names for the same icon)
MAP = {
    'preferences-system': ('preferences-system', {'#410DD9': '#2a313d', '#2F54F8': '#566274'}, ('systemsettings',)),
    'plasmadiscover': ('software-store', {}, ('org.kde.discover', 'muondiscover')),
    'utilities-terminal': ('utilities-terminal', {'#FF774D': '#46536a', '#BA0E55': '#121720'}, ('org.kde.konsole',)),
    'org.kde.dolphin': ('system-file-manager', {'rgb(105,137,137)': '#7f9dc0', 'rgb(77,100,111)': '#4a6688', '#4D646F': '#4a6688', 'rgb(240,135,5)': '#9db4d0'}, ('system-file-manager',)),
    'kwrite': ('accessories-text-editor', {}, ('org.kde.kwrite', 'accessories-text-editor')),
    'accessories-calculator': ('accessories-calculator', {'#35DCFF': '#8fabcd', '#0068FF': '#43597a'}, ('kcalc', 'org.kde.kcalc')),
    'utilities-system-monitor': ('utilities-system-monitor', {'#665AFF': '#566274', '#4300D7': '#2a313d', '#3D00B5': '#2a313d', '#00b5ed': '#7fb0e0', '#0a8bff': '#7fb0e0', '#00D8FF': '#cfe4fa'}, ('org.kde.plasma-systemmonitor', 'ksysguard')),
    'gwenview': ('gwenview', {'#3A2EC8': '#35558c', '#3d3bc9': '#3a5c94', '#3d40ca': '#3a5c94', '#7775d9': '#6d8fc4', '#352E86': '#2b4068', '#332075': '#263a5c', '#261c67': '#22334f',
                              '#C0A8FF': '#b9cdea', '#B385FF': '#9db4d8'}, ('org.kde.gwenview',)),
    'kmail': ('kmail', {'#1993ff': '#7fa6d0', '#ff6967': '#d98a90'}, ('org.kde.kmail', 'org.kde.kmail2', 'internet-mail', 'mail-client')),
}
INDEX='''[Icon Theme]
Name=Veil
Comment=Breeze Dark with a few refined app icons
Inherits=breeze-dark,breeze,hicolor
Example=org.kde.dolphin
FollowsColorScheme=true
DisplayDepth=32
KDE-Extensions=.svg
DesktopDefault=48
DesktopSizes=16,22,32,48,64,128,256
ToolbarDefault=22
ToolbarSizes=16,22,32,48
MainToolbarDefault=22
MainToolbarSizes=16,22,32,48
SmallDefault=16
SmallSizes=16,22,32,48
PanelDefault=48
PanelSizes=16,22,32,48,64,128,256
DialogDefault=32
DialogSizes=16,22,32,48,64,128,256
Directories=apps/scalable

[apps/scalable]
Size=64
MinSize=16
MaxSize=512
Context=Applications
Type=Scalable
'''
def keep_breeze_variants(dst,names):
    """KDE shortens unknown names inside a theme before it asks the parent theme, so without a copy
    preferences-system-network would show our preferences-system. Ship Breeze's own icon for those."""
    B='/usr/share/icons/breeze-dark'; index=open(B+'/index.theme').read(); dirs=[]; count=0
    for sec,body in re.findall(r'^\[([^\]]+/[^\]]+)\]\n(.*?)(?=^\[|\Z)',index,re.S|re.M):
        if '@' in sec or not os.path.isdir(f'{B}/{sec}'): continue
        hit=[f for f in sorted(os.listdir(f'{B}/{sec}')) if f.endswith('.svg') and any(f.startswith(n+'-') for n in names)]
        if not hit: continue
        os.makedirs(f'{dst}/{sec}',exist_ok=True); dirs.append((sec,body.strip()))
        for f in hit: open(f'{dst}/{sec}/{f}','wb').write(open(f'{B}/{sec}/{f}','rb').read()); count+=1
    t=open(dst+'/index.theme').read().replace('Directories=apps/scalable','Directories='+','.join(['apps/scalable']+[x for x,_ in dirs]))
    open(dst+'/index.theme','w').write(t+''.join(f'\n[{x}]\n{b}\n' for x,b in dirs)); return count
def build(dst):
    d=dst+'/apps/scalable/'; os.makedirs(d,exist_ok=True); open(dst+'/index.theme','w').write(INDEX)
    keep_breeze_variants(dst,[n for k,v in MAP.items() for n in (k,)+v[2]])
    for name,(src,colors,aliases) in MAP.items():
        s=open(ANT+src+'.svg').read()
        for a,b in colors.items():
            assert a in s,(name,a); s=s.replace(a,b)
        if name=='org.kde.dolphin':      # drop a stray blur filter
            s=re.sub(r'<g filter=.*?</g>','',s,count=1,flags=re.S); s=re.sub(r'<filter .*?</filter>','',s,flags=re.S)
        if name=='utilities-terminal':   # blue cursor
            i=s.index('<path fill="#FFF0F0" d="M68.77'); s=s[:i].replace('#FFF0F0','#eef2f8')+s[i:].replace('#FFF0F0','#5cc3f5')
        open(d+name+'.svg','w').write(s)
        for a in aliases: os.symlink(name+'.svg',d+a+'.svg')
