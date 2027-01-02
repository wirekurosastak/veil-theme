from PIL import Image, ImageStat
im={n:Image.open(f'/tmp/veil-style/p{n}.png').convert('RGB') for n in 'wb'}
R={'KCalc display':(1300,650,1660,682),'Konsole':(700,700,1200,900),'Dolphin list':(200,320,600,460),'Settings page':(930,425,1230,443),'Discover page':(1555,350,1840,362),'KWrite text':(400,815,560,848),'Dolphin side bar':(25,376,130,379),'Settings side bar':(660,380,890,384),'Discover side bar':(1290,320,1310,328),'panel':(640,1045,648,1062)}
for n,r in R.items():
    a=[ImageStat.Stat(i.crop(r)).median for i in im.values()]; print(f'{n:18} over white {a[0]}  over black {a[1]}  opacity {1-sum(x-y for x,y in zip(*a))/3/255:.2f}')
