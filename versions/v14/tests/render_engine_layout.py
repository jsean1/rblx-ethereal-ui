"""Render approximation from geometry emitted by actual Studio QA engine logs.
This is not a screenshot: it uses actual Roblox rectangles and styles, but
substitute fonts, approximate clipping/rotation and no image rendering. UIGradient is reconstructed from logged keypoints.
Usage: python3 tests/render_engine_layout.py QA_LOG.txt Overview output.png
"""
import json,sys,math,re,textwrap
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
source=Path(sys.argv[1]);page=sys.argv[2] if len(sys.argv)>2 else 'Overview';out=Path(sys.argv[3] if len(sys.argv)>3 else 'engine-layout-preview.png')
records=[]
for line in source.read_text(errors='replace').splitlines():
 if 'ETHEREAL_QA_GEOM|' not in line:continue
 try:r=json.JSONDecoder().raw_decode(line.split('ETHEREAL_QA_GEOM|',1)[1].lstrip())[0]
 except Exception:continue
 if r.get('page')==page:records.append(r)
if not records:raise SystemExit(f'No geometry for {page}')
window=next(r for r in records if r.get('name')=='EtherealWindow')
x0,y0=window['pos'];w0,h0=window['size'];margin=18;caption=30
scale=1.5;W=round((w0+2*margin)*scale);H=round((h0+2*margin+caption)*scale)
base=Image.new('RGBA',(W,H),(9,9,11,255))
children={};by={r['id']:r for r in records}
for r in records:children.setdefault(r.get('parent'),[]).append(r)
def xy(r):
 x,y=r['pos'];w,h=r['size'];return ((x-x0+margin)*scale,(y-y0+margin)*scale,w*scale,h*scale)
def inter(a,b):
 return (max(a[0],b[0]),max(a[1],b[1]),min(a[2],b[2]),min(a[3],b[3]))
def rgba(c,alpha=0):return tuple(c or [250,250,250])+(round(255*(1-float(alpha or 0))),)
def font(n,bold):
 file='/usr/share/fonts/truetype/artifacts/inter/Inter_'+('700Bold' if bold else '400Regular')+'.ttf'
 if not Path(file).exists():file='/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if bold else '')+'.ttf'
 return ImageFont.truetype(file,max(6,round(n*scale)))
def wraptext(d,text,ft,maxw,wrap):
 if not wrap:
  if d.textlength(text,font=ft)<=maxw:return [text]
  while len(text)>1 and d.textlength(text+'…',font=ft)>maxw:text=text[:-1]
  return [text+'…']
 rows=[]
 for para in text.splitlines() or ['']:
  cur=''
  for word in para.split():
   nextline=cur+' '+word if cur else word
   if d.textlength(nextline,font=ft)<=maxw or not cur:cur=nextline
   else:rows.append(cur);cur=word
  rows.append(cur)
 return rows
def interpolate(keys,t):
 if not keys:return 0
 if t<=keys[0][0]:return keys[0][1]
 if t>=keys[-1][0]:return keys[-1][1]
 for left,right in zip(keys,keys[1:]):
  if left[0]<=t<=right[0]:
   f=(t-left[0])/max(1e-9,right[0]-left[0]);a,b=left[1],right[1]
   return [x+(y-x)*f for x,y in zip(a,b)] if isinstance(a,list) else a+(b-a)*f
 return keys[-1][1]
def gradient_patch(g,col,w,h,radius):
 w=max(1,round(w));h=max(1,round(h))
 image=Image.new('RGBA',(w,h));d=ImageDraw.Draw(image)
 angle=math.radians(g.get('rotation',0));cx=math.cos(angle);cy=math.sin(angle)
 offset=g.get('offset',[0,0]);norm=max(abs(cx)+abs(cy),1e-9)
 def pixel(f):
  v=interpolate(g.get('color',[[0,[255,255,255]]]),f)
  a=interpolate(g.get('alpha',[[0,0]]),f)
  return tuple(round(col[k]*v[k]/255) for k in range(3))+(round(col[3]*(1-a)),)
 if abs(cx)<.001:
  for yy in range(h):
   f=.5+((yy/max(1,h-1)-.5-offset[1])*cy)/norm
   d.line((0,yy,w-1,yy),fill=pixel(f))
 elif abs(cy)<.001:
  for xx in range(w):
   f=.5+((xx/max(1,w-1)-.5-offset[0])*cx)/norm
   d.line((xx,0,xx,h-1),fill=pixel(f))
 else:
  for yy in range(h):
   for xx in range(w):
    f=.5+((xx/max(1,w-1)-.5-offset[0])*cx+(yy/max(1,h-1)-.5-offset[1])*cy)/norm
    d.point((xx,yy),fill=pixel(f))
 if radius:
  from PIL import ImageChops
  mask=Image.new('L',(w,h));ImageDraw.Draw(mask).rounded_rectangle((0,0,w-1,h-1),radius=radius,fill=255)
  image.putalpha(ImageChops.multiply(image.getchannel('A'),mask))
 return image
def render(r,clipping):
 x,y,w,h=xy(r)
 if w<.1 or h<.1:return
 if x+w<clipping[0] or y+h<clipping[1] or x>clipping[2] or y>clipping[3]:return
 local=Image.new('RGBA',(W,H));d=ImageDraw.Draw(local)
 box=(x,y,x+w,y+h);radius=min(w/2,h/2,max(0,r.get('radius',0)*scale))
 col=rgba(r.get('bg'),r.get('alpha',1))
 rot=r.get('rot',0)
 if col[3]:
  if abs(rot)>0.01:
   a=math.radians(rot);cx=x+w/2;cy=y+h/2
   polygon=[]
   for xx,yy in ((-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2)):polygon.append((cx+xx*math.cos(a)-yy*math.sin(a),cy+xx*math.sin(a)+yy*math.cos(a)))
   d.polygon(polygon,fill=col)
  else:
   if r.get("gradient"):
    patch=gradient_patch(r["gradient"],col,w,h,radius);local.alpha_composite(patch,(round(x),round(y)))
   else:d.rounded_rectangle(box,radius=radius,fill=col)
 stroke=r.get('stroke')
 if stroke:
  d.rounded_rectangle(box,radius=radius,outline=rgba(stroke.get('color'),stroke.get('alpha',0)),width=max(1,round(stroke.get('thickness',1)*scale)))
 txt=r.get('text')
 if txt and r.get('textAlpha',0)<1:
  ft=font(r.get('textSize',13),'Bold' in r.get('font',''))
  pad=1*scale;leftpad=rightpad=pad
  # Recover text inset for native search/navigation icons from their actual
  # descendant positions (UIPadding isn't a GuiObject in geometry records).
  for child in children.get(r['id'],[]):
   if child.get('name','').startswith('Icon_'):
    cx,cy,cw,ch=xy(child);leftpad=max(leftpad,cx+cw-x+5*scale)
   elif child.get('name')=='ShortcutHint':
    cx,cy,cw,ch=xy(child);rightpad=max(rightpad,x+w-cx+4*scale)
  rows=wraptext(d,txt,ft,max(1,w-leftpad-rightpad),r.get('wrap',False))
  lineheight=max(1,round(r.get('textSize',13)*scale*1.13))
  rows=rows[:max(1,int(h//lineheight))]
  total=len(rows)*lineheight
  ty=y+(h-total)/2 if r.get('vAlign')=='Center' else y+pad if r.get('vAlign')=='Top' else y+h-total-pad
  for i,line in enumerate(rows):
   length=d.textlength(line,font=ft)
   align=r.get('align','Left')
   tx=x+leftpad+(w-leftpad-rightpad-length)/2 if align=='Center' else x+w-rightpad-length if align=='Right' else x+leftpad
   d.text((tx,ty+i*lineheight),line,font=ft,fill=rgba(r.get('textColor'),r.get('textAlpha',0)),anchor='lt')
 # Clip this visual to ancestor clipping; text is additionally confined to its rectangle.
 c=tuple(round(v) for v in clipping)
 c=(max(0,c[0]),max(0,c[1]),min(W,c[2]),min(H,c[3]))
 if c[2]>c[0] and c[3]>c[1]:base.alpha_composite(local.crop(c),dest=(c[0],c[1]))
 nextclip=inter(clipping,box) if r.get('clip') else clipping
 for child in sorted(children.get(r['id'],[]),key=lambda c:(c.get('z',1),c['id'])):render(child,nextclip)
# Render just the requested window, including its visible tree. Overlay popup
# is outside Window and is drawn separately if visible in the chosen page.
clip=(0,0,W,H-caption*scale)
render(window,clip)
overlay=next((r for r in records if r.get('name')=='Overlay'),None)
if overlay:
 for item in sorted(children.get(overlay['id'],[]),key=lambda c:(c.get('z',1),c['id'])):render(item,clip)
d=ImageDraw.Draw(base)
d.text((margin*scale,(h0+2*margin+8)*scale),"STUDIO GEOMETRY RECONSTRUCTION • substitute fonts; avatar image omitted; not a native screenshot",font=font(10,False),fill=(161,161,170,255))
base.convert('RGB').resize((round(W/scale),round(H/scale)),Image.Resampling.LANCZOS).save(out)
print(f'{out}: {len(records)} engine geometry records; approximation, not native screenshot')
