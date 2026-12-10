"""Cut 32x32 dialogue portraits for the sand, wind and lightning mages from the big AI sheets.
Usage: python3 tools/portraits_from_sheets.py <dir with art_in/b01_2.png and art_in/b02_1.png>  (writes assets/dungeon/portrait_*_mage.png)
"""
import sys, numpy as np
from PIL import Image
from scipy import ndimage
T=sys.argv[1]
def first_figure(path, row):
    a=np.array(Image.open(path).convert('RGBA')); al=a[...,3]>200
    rows=np.where(al.any(1))[0]
    # split into bands of rows
    bands=[];start=rows[0];prev=rows[0]
    for r in rows[1:]:
        if r-prev>8: bands.append((start,prev)); start=r
        prev=r
    bands.append((start,prev))
    bands=[b for b in bands if b[1]-b[0]>40]
    y0,y1=bands[row]
    cols=np.where(al[y0:y1+1].any(0))[0]
    x0=cols[0]; x=x0
    while x+1<len(al[0]) and al[y0:y1+1,x+1].any(): x+=1
    # extend across small gaps (<6px)
    return a, x0, y0, x, y1
out={}
for name,path,row in [('sand',T+'/art_in/b01_2.png',0),('wind',T+'/art_in/b01_2.png',1),('lightning',T+'/art_in/b02_1.png',0)]:
    a,x0,y0,x1,y1=first_figure(path,row)
    h=y1-y0; w=x1-x0
    side=int(h*0.42)
    cx=x0+w*0.6
    box=(int(cx-side/2), int(y0+h*0.08), int(cx+side/2), int(y0+h*0.08)+side)
    im=Image.fromarray(a).crop(box)
    im=im.resize((32,32),Image.LANCZOS)
    arr=np.array(im); arr[...,3]=np.where(arr[...,3]>128,255,0)
    p=Image.fromarray(arr).quantize(24).convert('RGBA')
    arr=np.array(p); arr[...,3]=np.where(np.array(im)[...,3]>128,255,0)
    bg=Image.new('RGBA',(32,32),(58,40,32,255)); bg.alpha_composite(Image.fromarray(arr))
    bg.save(f'assets/dungeon/portrait_{name}_mage.png'); print(name, box)
