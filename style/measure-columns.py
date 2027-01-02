from PIL import Image, ImageStat
R={'column 1':(216,195,455,900),'column 2':(500,560,740,900),'footer':(960,872,1690,908),'middle':(800,760,1600,860),'panel':(730,1032,1200,1068)}
for k,t in ((1,'right after opening'),(3,'4 seconds later'),(4,'after minimizing')):
    w,b=[Image.open(f'/tmp/veil-style/{n}-{k}.png').convert('RGB') for n in ('ow','ok')]; print(t)
    for n,r in R.items():
        p,q=[[round(x) for x in ImageStat.Stat(i.crop(r)).median] for i in (w,b)]; print(f'   {n:9} over white {p} over black {q} opacity {1-sum(x-y for x,y in zip(p,q))/3/255:.2f}')
