import sys
from PIL import Image, ImageDraw
out=sys.argv[1]; files=sys.argv[2:]
ims=[Image.open(f).convert('RGB').resize((640,360)) for f in files]
cols=2; rows=(len(ims)+1)//2
M=Image.new('RGB',(640*cols,360*rows),'black')
for i,(im,f) in enumerate(zip(ims,files)):
    d=ImageDraw.Draw(im); d.text((8,8),f.split('/')[-1],fill='yellow')
    M.paste(im,((i%cols)*640,(i//cols)*360))
M.save(out)
