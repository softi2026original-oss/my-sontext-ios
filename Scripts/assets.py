#!/usr/bin/env python3
"""Regenerate the original app icon, and fetch five exact upstream fonts when absent."""
from pathlib import Path
import math, struct, urllib.parse, urllib.request, json, hashlib
from PIL import Image, ImageDraw, ImageFilter

ROOT=Path(__file__).resolve().parents[1]
REV="ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9"
FONTS=[("manrope","Manrope[wght].ttf","Manrope"),("literata","Literata[opsz,wght].ttf","Literata"),("oswald","Oswald[wght].ttf","Oswald"),("exo2","Exo2[wght].ttf","Exo2"),("rubikmonoone","RubikMonoOne-Regular.ttf","RubikMonoOne")]
def sfnt(path):
    d=path.read_bytes(); num=struct.unpack_from(">H",d,4)[0]
    tabs={d[p:p+4].decode():struct.unpack_from(">II",d,p+8) for p in range(12,12+16*num,16)}
    ns=tabs["name"][0]; _,cnt,sto=struct.unpack_from(">3H",d,ns); names=[]
    for p in range(ns+6,ns+6+cnt*12,12):
        plat,_,lang,i,n,off=struct.unpack_from(">6H",d,p)
        if i==6 and plat in (0,3): names.append(d[ns+sto+off:ns+sto+off+n].decode("utf-16be"))
    c=tabs["cmap"][0]; n=struct.unpack_from(">H",d,c+2)[0]; support=set()
    for j in range(n):
        platform,_,off=struct.unpack_from(">HHI",d,c+4+j*8)
        if platform not in (0,3): continue
        pos=c+off; fmt=struct.unpack_from(">H",d,pos)[0]
        if fmt==4:
            k=struct.unpack_from(">H",d,pos+6)[0]//2
            end=struct.unpack_from(">"+str(k)+"H",d,pos+14)
            start=struct.unpack_from(">"+str(k)+"H",d,pos+16+k*2)
            for a,b in zip(start,end): support.update(range(max(a,0x400),min(b,0x460)+1))
        elif fmt==12:
            ng=struct.unpack_from(">I",d,pos+12)[0]
            for j in range(ng):
                a,b,_=struct.unpack_from(">III",d,pos+16+j*12)
                support.update(range(max(a,0x400),min(b,0x460)+1))
    letters="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
    assert names and all(ord(x) in support for x in letters),path
    return names[0]

fd=ROOT/"Resources/Fonts"; fd.mkdir(parents=True,exist_ok=True)
rows=[]
for folder,src,alias in FONTS:
    for fn,dest in [(src,fd/(alias+".ttf")),("OFL.txt",fd/(alias+"-OFL.txt"))]:
        if not dest.exists():
            url=f"https://raw.githubusercontent.com/google/fonts/{REV}/ofl/{folder}/"+urllib.parse.quote(fn)
            with urllib.request.urlopen(url,timeout=30) as resp: dest.write_bytes(resp.read())
    ps=sfnt(fd/(alias+".ttf")); lic=(fd/(alias+"-OFL.txt")).read_text(encoding="utf-8-sig")
    assert "SIL OPEN FONT LICENSE" in lic.upper()
    rows.append(dict(file=alias+".ttf",postscript=ps,source=f"https://github.com/google/fonts/tree/{REV}/ofl/{folder}",license=alias+"-OFL.txt",sha256=hashlib.sha256((fd/(alias+".ttf")).read_bytes()).hexdigest()))
(fd/"Credits.json").write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding="utf-8")

def outline(start, segments):
    points=[start]
    for seg in segments:
        if len(seg)==2: points.append(seg); continue
        a=points[-1]; x,y,z=seg
        for k in range(1,21):
            t=k/20; u=1-t
            points.append(tuple(u**3*a[i]+3*u*u*t*x[i]+3*u*t*t*y[i]+t*t*t*z[i] for i in [0,1]))
    return points

# A single light folded sheet and dark ink note against a navy winter-night backdrop.
n=1024
bg=Image.new("RGB",(n,n)); pix=bg.load()
for y in range(n):
    for x in range(n):
        a=max(0,1-((x/n-.32)**2+(y/n-.18)**2)**.5)
        pix[x,y]=(round(9+20*a),round(17+32*a),round(31+48*a))
sheet=outline((355,220),[(607,220),(729,343),(729,746),((729,781),(709,798),(675,798)),(355,798),((321,798),(296,782),(296,745)),(296,275),((296,242),(322,220),(355,220))])
shadow=Image.new("L",(n,n),0)
ImageDraw.Draw(shadow).polygon([(x,y+20) for x,y in sheet],fill=120)
bg.paste((2,6,14),mask=shadow.filter(ImageFilter.GaussianBlur(25)))
draw=ImageDraw.Draw(bg)
draw.polygon(sheet,fill=(227,239,250))
fold=outline((607,220),[(729,343),(639,343),((616,343),(607,332),(607,313)),(607,220)])
draw.polygon(fold,fill=(170,202,229))
ink=(36,74,114)
stem=outline((521,407),[((559,413),(576,433),(606,451)),((640,471),(659,484),(658,534)),((647,521),(638,505),(605,494)),((584,485),(565,478),(557,468)),(557,616),(521,616),(521,407)])
draw.polygon(stem,fill=ink)
angle=-0.35
note=[(488+71*math.cos(t)*math.cos(angle)-45*math.sin(t)*math.sin(angle),628+71*math.cos(t)*math.sin(angle)+45*math.sin(t)*math.cos(angle)) for t in (k*2*math.pi/100 for k in range(100))]
draw.polygon(note,fill=ink)

assets=ROOT/"Resources/Assets.xcassets"; out=assets/"AppIcon.appiconset"; out.mkdir(parents=True,exist_ok=True)
(assets/"Contents.json").write_text(json.dumps({"info":{"author":"xcode","version":1}}),encoding="utf-8")
icons=[]
for sz,scale in [(20,2),(20,3),(29,2),(29,3),(40,2),(40,3),(60,2),(60,3)]:
    name=f"i{sz}-{scale}.png"; bg.resize((sz*scale,sz*scale),Image.Resampling.LANCZOS).save(out/name)
    icons.append(dict(idiom="iphone",size=f"{sz}x{sz}",scale=f"{scale}x",filename=name))
bg.save(out/"marketing.png"); icons.append(dict(idiom="ios-marketing",size="1024x1024",scale="1x",filename="marketing.png"))
(out/"Contents.json").write_text(json.dumps({"images":icons,"info":{"author":"xcode","version":1}}),encoding="utf-8")
launch=assets/"LaunchColor.colorset"; launch.mkdir(exist_ok=True)
(launch/"Contents.json").write_text(json.dumps({"colors":[{"idiom":"universal","color":{"color-space":"srgb","components":{"alpha":"1.0","red":"0.043","green":"0.082","blue":"0.141"}}}],"info":{"author":"xcode","version":1}}),encoding="utf-8")
print("Icon variants:", len(icons), "| Licensed fonts with Russian glyphs:", len(rows))