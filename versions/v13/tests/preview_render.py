"""Offline structural preview; not Roblox rendering. Run with Luau CLI path as argument."""
from pathlib import Path
import subprocess, tempfile, sys, math, json
from PIL import Image, ImageDraw, ImageFont
base=Path(__file__).resolve().parent
project=base.parent
W,H=1100,720
mock=(base/'engine_mock.luau').read_text().replace('AbsoluteSize=Vector2.new(560,380)','AbsoluteSize=Vector2.new(1100,720)')
demo=(project/'Demo.client.luau').read_text()
demo=demo.replace('local ReplicatedStorage=game:GetService("ReplicatedStorage")\nlocal UI=require(ReplicatedStorage:WaitForChild("EtherealUI"))\n','')
# supply local player GUI via options or a mock service
demo=demo.replace('UI.new({','UI.new({Parent=host,',1)
export=r'''
drain()
local function esc(s)
 return '"'..s:gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n'):gsub('\r','\\r'):gsub('\t','\\t')..'"'
end
local function val(v)
 local tp=type(v)
 if tp=="string" then return esc(v) end
 if tp=="number" or tp=="boolean" then return tostring(v) end
 if tp=="table" then
  local out={}
  for k,x in pairs(v) do
   if type(k)=="string" and k:sub(1,1)~="_" and type(x)~="function" then table.insert(out,esc(k)..":"..val(x)) end
  end
  return "{"..table.concat(out,",").."}"
 end
 return "null"
end
local function j(x)
 local fields={}
 for _,k in ipairs({"ClassName","Name","Visible","Size","Position","AnchorPoint","BackgroundColor3","BackgroundTransparency","Text","TextColor3","TextSize","TextTransparency","TextYAlignment","TextXAlignment","TextWrapped","TextTruncate","Font","Rotation","ZIndex","LayoutOrder","AutomaticSize","ClipsDescendants","FillDirection","Padding","PaddingLeft","PaddingRight","PaddingTop","PaddingBottom","CornerRadius","Thickness","Color","Transparency","HorizontalAlignment","VerticalAlignment","Enabled","CanvasPosition","ImageTransparency"}) do
  if x[k]~=nil then table.insert(fields,esc(k)..":"..val(x[k])) end
 end
 local children={}
 for _,c in ipairs(x:GetChildren()) do table.insert(children,j(c)) end
 table.insert(fields,'"children":['..table.concat(children,",").."]")
 return "{"..table.concat(fields,",").."}"
end
print(j(host))
'''
def tree():
 with tempfile.TemporaryDirectory() as d:
  f=Path(d)/'preview.luau';f.write_text(mock+'\nlocal UI=(function()\n'+(project/'EtherealUI.luau').read_text()+'\nend)()\nlocal host=Instance.new("Folder")\n'+demo+export)
  out=subprocess.check_output([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],text=True)
 return json.loads(out.strip().splitlines()[-1])
def ud(v,b): return (v or {}).get('Scale',0)*b+(v or {}).get('Offset',0)
def pair(v,w,h): return (ud((v or {}).get('X'),w),ud((v or {}).get('Y'),h))
def color(v,default): return tuple(round((v or {}).get(k,x/255)*255) for k,x in zip('RGB',default))
def gui(n):return not n['ClassName'].startswith('UI') and n.get('Visible',True)
def prop(n,c):return next((k for k in n['children'] if k['ClassName']==c),{})
def plan(n,w,h):
 kids=sorted([k for k in n['children'] if gui(k)],key=lambda x:x.get('LayoutOrder',0))
 pad=prop(n,'UIPadding');l,r=ud(pad.get('PaddingLeft'),w),ud(pad.get('PaddingRight'),w);t,b=ud(pad.get('PaddingTop'),h),ud(pad.get('PaddingBottom'),h)
 pw,ph=max(0,w-l-r),max(0,h-t-b)
 ll=prop(n,'UIListLayout');horizontal=ll.get('FillDirection')=='Horizontal'
 cursor=0; result=[]
 for c in kids:
  cw,ch=pair(c.get('Size'),pw,ph)
  if c['ClassName'] in ('Folder','ScreenGui'):cw,ch=pw,ph
  auto=c.get('AutomaticSize','')
  if auto in ('Y','XY') and c['children']:
   _,content=plan(c,max(0,cw),max(0,ch));ch=max(ch,content)
  if auto in ('X','XY') and c.get('Text'):cw=max(cw,len(c['Text'])*c.get('TextSize',14)*.6)
  cx,cy=pair(c.get('Position'),pw,ph);anc=c.get('AnchorPoint',{});cx-=anc.get('X',0)*cw;cy-=anc.get('Y',0)*ch
  if ll:
   cx,cy=(cursor,0) if horizontal else (0,cursor)
   cursor+=(cw if horizontal else ch)+ud(ll.get('Padding'),pw if horizontal else ph)
  result.append((c,cx+l,cy+t,max(0,cw),max(0,ch)))
 return result,max([y+ch+b for c,x,y,cw,ch in result]+[t+b])
img=Image.new('RGB',(W,H+34),(8,10,13))
fontdir=Path('/usr/share/fonts/truetype/dejavu')
def font(size,b=False):return ImageFont.truetype(str(fontdir/('DejaVuSans-Bold.ttf' if b else 'DejaVuSans.ttf')),max(6,round(size)))
def draw(n,x,y,w,h,clip):
 if w<.5 or h<.5 or not n.get('Visible',True):return
 cx,cy,cr,cb=clip;rect=(round(x),round(y),round(x+w),round(y+h))
 if cr<=x or cb<=y or cx>=x+w or cy>=y+h:return
 layer=Image.new('RGBA',img.size);d=ImageDraw.Draw(layer)
 if n['ClassName'] not in ('ScreenGui','Folder'):
  bg=color(n.get('BackgroundColor3'),(255,255,255));alpha=round(255*(1-n.get('BackgroundTransparency',0)))
  radius=ud(prop(n,'UICorner').get('CornerRadius'),min(w,h));stroke=prop(n,'UIStroke')
  outline=color(stroke.get('Color'),(80,80,80)) if stroke else None
  if alpha or outline: d.rounded_rectangle(rect,radius=radius,fill=(*bg,alpha) if alpha else None,outline=outline,width=max(1,round(stroke.get('Thickness',1))))
  if n.get('Text') and n['ClassName'] in ('TextLabel','TextButton','TextBox'):
   size=n.get('TextSize',14);f=font(size,'Bold' in n.get('Font','') or 'Medium' in n.get('Font',''));s=n['Text'];tc=color(n.get('TextColor3'),(0,0,0))
   lines=s.splitlines()
   if n.get('TextTruncate')=='AtEnd':
    lines=[(v if d.textlength(v,font=f)<=w else next((v[:i]+'…' for i in range(len(v),0,-1) if d.textlength(v[:i]+'…',font=f)<=w),'…')) for v in lines]
   for i,v in enumerate(lines):
    tw=d.textlength(v,font=f);tx=x+({'Left':2,'Right':w-tw-2}.get(n.get('TextXAlignment'),(w-tw)/2));ty=y+(h-len(lines)*size*1.2)/2+i*size*1.2
    d.text((int(tx),int(ty)),v,font=f,fill=(*tc,round(255*(1-n.get('TextTransparency',0)))))
  # Shape rotations are intentionally not emulated exactly: warn users.
 crop=(max(0,round(cx)),max(0,round(cy)),min(W,round(cr)),min(H,round(cb)))
 if crop[2]>crop[0] and crop[3]>crop[1]:
  part=layer.crop(crop);img.paste(part,(crop[0],crop[1]),part)
 if n.get('ClipsDescendants') or n['ClassName']=='ScrollingFrame':clip=(max(cx,x),max(cy,y),min(cr,x+w),min(cb,y+h))
 children,_=plan(n,w,h)
 for c,ax,ay,cw,ch in sorted(children,key=lambda z:z[0].get('ZIndex',1)):draw(c,x+ax,y+ay,cw,ch,clip)
root=tree()
draw(root,0,0,W,H,(0,0,W,H))
d=ImageDraw.Draw(img);d.text((8,H+10),'OFFLINE APPROXIMATION • derived from Luau instance tree; not a Studio screenshot',fill='#c6cbd3',font=font(13))
img.save(project/'preview-approximation.png')
print(project/'preview-approximation.png')
