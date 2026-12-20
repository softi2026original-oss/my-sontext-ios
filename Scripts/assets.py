#!/usr/bin/env python3
"""Regenerate the original app icon, and fetch fifteen exact upstream fonts when absent."""
from pathlib import Path
import math, struct, urllib.parse, urllib.request, json, hashlib, sys

ROOT=Path(__file__).resolve().parents[1]
REV="ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9"
FONTS=[("manrope","Manrope[wght].ttf","Manrope"),("literata","Literata[opsz,wght].ttf","Literata"),("oswald","Oswald[wght].ttf","Oswald"),("exo2","Exo2[wght].ttf","Exo2"),("rubikmonoone","RubikMonoOne-Regular.ttf","RubikMonoOne")]
FONTS += [
    ("lora","Lora[wght].ttf","Lora"), ("cuprum","Cuprum[wght].ttf","Cuprum"),
    ("russoone","RussoOne-Regular.ttf","RussoOne"), ("caveat","Caveat[wght].ttf","Caveat"),
    ("play","Play-Regular.ttf","Play"), ("montserrat","Montserrat[wght].ttf","Montserrat"),
    ("unbounded","Unbounded[wght].ttf","Unbounded"), ("firacode","FiraCode[wght].ttf","FiraCode"),
    ("comfortaa","Comfortaa[wght].ttf","Comfortaa"), ("badscript","BadScript-Regular.ttf","BadScript"),
]
DISPLAY={"Exo2":"Exo 2","RubikMonoOne":"Rubik Mono One","RussoOne":"Russo One","FiraCode":"Fira Code","BadScript":"Bad Script"}
GROUP={**dict.fromkeys(("Oswald","RubikMonoOne","RussoOne","Unbounded","Comfortaa"),"display"),
       **dict.fromkeys(("Caveat","BadScript"),"handwritten"),"FiraCode":"mono"}
VERIFY="--verify-only" in sys.argv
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
            for i,(a,b) in enumerate(zip(start,end)):
                delta=struct.unpack_from(">h",d,pos+16+k*4+i*2)[0]
                rp=pos+16+k*6+i*2
                off=struct.unpack_from(">H",d,rp)[0]
                for cp in range(max(a,0x400),min(b,0x460)+1):
                    glyph=struct.unpack_from(">H",d,rp+off+2*(cp-a))[0] if off else cp
                    if (not off or glyph) and (glyph+delta)&65535: support.add(cp)
        elif fmt==12:
            ng=struct.unpack_from(">I",d,pos+12)[0]
            for j in range(ng):
                a,b,glyph=struct.unpack_from(">III",d,pos+16+j*12)
                support.update(cp for cp in range(max(a,0x400),min(b,0x460)+1) if glyph+cp-a)
    letters="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
    assert names and all(ord(x) in support for x in letters),path
    return names[0]

fd=ROOT/"Resources/Fonts"; fd.mkdir(parents=True,exist_ok=True)
rows=[]
for folder,src,alias in FONTS:
    for fn,dest in [(src,fd/(alias+".ttf")),("OFL.txt",fd/(alias+"-OFL.txt"))]:
        if not dest.exists():
            if VERIFY: raise FileNotFoundError(dest)
            url=f"https://raw.githubusercontent.com/google/fonts/{REV}/ofl/{folder}/"+urllib.parse.quote(fn)
            with urllib.request.urlopen(url,timeout=30) as resp: dest.write_bytes(resp.read())
    ps=sfnt(fd/(alias+".ttf")); lic=(fd/(alias+"-OFL.txt")).read_text(encoding="utf-8-sig")
    assert "SIL OPEN FONT LICENSE" in lic.upper()
    rows.append(dict(id=alias,display=DISPLAY.get(alias,alias),group=GROUP.get(alias,"neutral"),file=alias+".ttf",postscript=ps,source=f"https://github.com/google/fonts/tree/{REV}/ofl/{folder}",license=alias+"-OFL.txt",sha256=hashlib.sha256((fd/(alias+".ttf")).read_bytes()).hexdigest()))
credits=fd/"Credits.json"
assert len(rows)==len({r["postscript"] for r in rows})==15
if VERIFY:
    assert json.loads(credits.read_text(encoding="utf-8"))==rows,"Credits do not match exact font bytes"
    out=ROOT/"Resources/Assets.xcassets/AppIcon.appiconset"
    icons=json.loads((out/"Contents.json").read_text())["images"]
    assert len(icons)==9
    for icon in icons:
        content=(out/icon["filename"]).read_bytes()
        px=int(icon["size"].split("x")[0])*int(icon["scale"][0])
        assert content[:8]==b"\x89PNG\r\n\x1a\n" and content[-8:-4]==b"IEND",icon
        assert struct.unpack_from(">IIBB",content,16)==(px,px,8,2),icon
    print("Verified 15 licenses, real Cyrillic glyph mappings, font checksums and 9 opaque icons.")
    sys.exit(0)
credits.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")

from PIL import Image, ImageDraw

def outline(start, segments):
    points=[start]
    for seg in segments:
        if len(seg)==2: points.append(seg); continue
        a=points[-1]; x,y,z=seg
        for k in range(1,21):
            t=k/20; u=1-t
            points.append(tuple(u**3*a[i]+3*u*u*t*x[i]+3*u*t*t*y[i]+t*t*t*z[i] for i in [0,1]))
    return points

# Flat midnight winter: a moon and a two-layer snowfield behind a folded page.
n=1024
bg=Image.new("RGB",(n,n),"#183350")
draw=ImageDraw.Draw(bg)
draw.ellipse((677,134,785,242),fill="#DFEAF4")
for x,y,r in [(242,189,8),(835,300,9),(173,440,9),(842,507,7),(347,138,6),(729,343,7)]:
    draw.ellipse((x-r,y-r,x+r,y+r),fill="#A6C3D7")
draw.polygon(outline((0,696),[((162,586),(277,587),(415,672)),((628,797),(777,594),(1024,652)),(1024,1024),(0,1024)]),fill="#527DA0")
draw.polygon(outline((0,806),[((205,706),(323,810),(551,828)),((732,842),(887,760),(1024,730)),(1024,1024),(0,1024)]),fill="#8FB3CE")
sheet=outline((355,220),[(607,220),(729,343),(729,746),((729,781),(709,798),(675,798)),(355,798),((321,798),(296,782),(296,745)),(296,275),((296,242),(322,220),(355,220))])
draw.polygon([(x+14,y+16) for x,y in sheet],fill="#274966")
draw.polygon(sheet,fill=(227,239,250))
fold=outline((607,220),[(729,343),(639,343),((616,343),(607,332),(607,313)),(607,220)])
draw.polygon(fold,fill=(170,202,229))
ink=(36,74,114)
stem=outline((521,407),[((559,413),(576,433),(606,451)),((640,471),(659,484),(658,534)),((647,521),(638,505),(605,494)),((584,485),(565,478),(557,468)),(557,616),(521,616),(521,407)])
draw.polygon(stem,fill=ink)
angle=-0.35
note=[(488+71*math.cos(t)*math.cos(angle)-45*math.sin(t)*math.sin(angle),628+71*math.cos(t)*math.sin(angle)+45*math.sin(t)*math.cos(angle)) for t in (k*2*math.pi/100 for k in range(100))]
draw.polygon(note,fill=ink)

# Pencil, drawn over the lower-right of the page, with a bright shaft and clear lead.
draw.line([(611,745),(786,570)],fill="#20384D",width=100)
draw.line([(620,733),(793,560)],fill="#F0B46D",width=71)
draw.line([(620,720),(793,547)],fill="#FFD39B",width=17)
draw.polygon([(584,732),(631,779),(566,798)],fill="#FCDEC1")
draw.polygon([(576,764),(600,788),(566,798)],fill="#20384D")
draw.line([(765,539),(802,576)],fill="#C87673",width=31)

assets=ROOT/"Resources/Assets.xcassets"; out=assets/"AppIcon.appiconset"; out.mkdir(parents=True,exist_ok=True)
icons=[]
for sz,scale in [(20,2),(20,3),(29,2),(29,3),(40,2),(40,3),(60,2),(60,3)]:
    name=f"i{sz}-{scale}.png"; bg.resize((sz*scale,sz*scale),Image.Resampling.LANCZOS).save(out/name)
    icons.append(dict(idiom="iphone",size=f"{sz}x{sz}",scale=f"{scale}x",filename=name))
bg.save(out/"marketing.png"); icons.append(dict(idiom="ios-marketing",size="1024x1024",scale="1x",filename="marketing.png"))
(out/"Contents.json").write_text(json.dumps({"images":icons,"info":{"author":"xcode","version":1}}),encoding="utf-8")
print("Icon variants:", len(icons), "| Licensed fonts with Russian glyphs:", len(rows))
