"""Render a compact, schematic V15 feature gallery. Source data/design values
are literal public demo fixtures; no screenshots or personal account data."""
from pathlib import Path
from xml.sax.saxutils import escape
from xml.etree import ElementTree
P=Path(__file__).resolve().parent
C={"bg":"#09090b","surface":"#121215","popover":"#18181b","border":"#27272a","text":"#fafafa","muted":"#a1a1aa","subtle":"#71717a","primary":"#3b82f6","success":"#10b981","warning":"#f59e0b","danger":"#f43f5e","purple":"#8b5cf6"}
s=[]
def add(t):s.append(t)
def rect(x,y,w,h,fill="surface",r=0,stroke=None,opacity=None):
    a=f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{C.get(fill,fill)}"'
    if stroke:a+=f' stroke="{C.get(stroke,stroke)}"'
    if opacity is not None:a+=f' opacity="{opacity}"'
    add(a+'/>')
def line(x,y,X,Y,color="border",width=1,dash=None):
    a=f'<path d="M{x} {y}L{X} {Y}" fill="none" stroke="{C.get(color,color)}" stroke-width="{width}" stroke-linecap="round"'
    if dash:a+=f' stroke-dasharray="{dash}"'
    add(a+'/>')
def circle(x,y,r,color,stroke=None):
    add(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{C.get(color,color)}"'+(f' stroke="{C.get(stroke,stroke)}"' if stroke else '')+'/>')
def text(x,y,v,size=13,color="text",weight=400,anchor="start"):
    add(f'<text x="{x}" y="{y}" fill="{C.get(color,color)}" font-size="{size}" font-weight="{weight}" text-anchor="{anchor}">{escape(str(v))}</text>')
def badge(x,y,label,color="success",w=61):
    rect(x,y,w,21,color,10,opacity=".12");text(x+w/2,y+14,label,11,color,600,"middle")
def button(x,y,w,label,primary=False):
    rect(x,y,w,28,"primary" if primary else "popover",7,None if primary else "border")
    text(x+w/2,y+18,label,12,"text",600,"middle")
def sw(x,y,on=True):
    rect(x,y,36,20,"primary" if on else "border",10)
    circle(x+(26 if on else 10),y+10,7,"text" if on else "muted")
def chevron(x,y):
    add(f'<path d="M{x} {y-4}l4 4-4 4" fill="none" stroke="{C["muted"]}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>')
def icon(x,y,kind,color="muted"):
    v=C[color]
    if kind=="search":add(f'<circle cx="{x+6}" cy="{y+6}" r="5" fill="none" stroke="{v}" stroke-width="1.4"/><path d="M{x+10} {y+10}l5 5" stroke="{v}" stroke-width="1.6" stroke-linecap="round"/>')
    elif kind=="layers":rect(x,y,15,11,"popover",2,color);rect(x+4,y+4,12,10,"popover",2,color)
    elif kind=="settings":add(f'<circle cx="{x+8}" cy="{y+8}" r="5.5" fill="none" stroke="{v}" stroke-width="1.3"/><circle cx="{x+8}" cy="{y+8}" r="2" fill="{v}"/>')
    elif kind=="code":add(f'<path d="M{x+5} {y+3}l-4 5 4 5m6-10 4 5-4 5m-2-12-2 14" fill="none" stroke="{v}" stroke-width="1.3" stroke-linejoin="round"/>')
    elif kind=="file":rect(x+3,y+1,11,14,"popover",2,color);line(x+6,y+6,x+11,y+6,color);line(x+6,y+10,x+11,y+10,color)
    else:rect(x+1,y+3,13,11,"popover",3,color)
def path_for(values,x,y,w,h,lo=0,hi=None):
    hi=hi if hi is not None else max(values);n=len(values)
    pts=[(x+i*w/(n-1),y+h-(v-lo)/(hi-lo)*h) for i,v in enumerate(values)]
    # Same harmonic tangents as native chart. Each cubic interval follows
    # its actual source samples and remains monotone within the interval.
    def tangent(a,b):return 0 if a*b<=0 else 2*a*b/(a+b)
    p=[f'M{pts[0][0]:.1f} {pts[0][1]:.1f}']
    for i,(u,v) in enumerate(zip(pts,pts[1:])):
        y0=pts[max(0,i-1)][1];y1=u[1];y2=v[1];y3=pts[min(n-1,i+2)][1]
        a=tangent(y1-y0,y2-y1);b=tangent(y2-y1,y3-y2);step=v[0]-u[0]
        p.append(f'C{u[0]+step/3:.1f} {y1+a/3:.1f} {v[0]-step/3:.1f} {y2-b/3:.1f} {v[0]:.1f} {y2:.1f}')
    return ''.join(p)
def spark(values,x,y,w,h):
    d=path_for(values,x,y,w,h,min(values)-1,max(values)+1)
    add(f'<path d="{d}" fill="none" stroke="{C["primary"]}" stroke-width="1.7" stroke-linecap="round"/>')
def panel(x,y,w,h,kicker,title,caption):
    rect(x,y,w,h,"surface",18,"border")
    text(x+20,y+28,kicker,11,"primary",700)
    text(x+20,y+54,title,20,"text",600)
    text(x+20,y+75,caption,13,"muted")
add('<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="1000" viewBox="0 0 1440 1000" role="img" aria-labelledby="title desc">')
add('<title id="title">Ethereal UI for Roblox — illustrated V15 feature gallery</title><desc id="desc">Three schematic panels illustrating the native dashboard, floating controls and command search with account actions. Rendered from the V15 demo fixtures and dark color tokens; this is not a screenshot.</desc>')
add('<defs><linearGradient id="area" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#3b82f6" stop-opacity=".23"/><stop offset="1" stop-color="#3b82f6" stop-opacity=".02"/></linearGradient></defs>')
add('<g font-family="Inter,system-ui,-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif">')
rect(0,0,1440,1000,"bg",0)
text(28,41,"Ethereal UI",32,"text",700);text(30,66,"Native Roblox UI library",15,"muted")
rect(1132,22,280,31,"popover",15,"border");text(1272,42,"ILLUSTRATED PREVIEW  ·  V15",12,"muted",600,"middle")
# Overview top
overview_start=len(s)
panel(28,88,1384,516,"01  ANALYTICS OVERVIEW","Data-first dashboards","Four responsive metrics, local report actions, chart modes and quota cards.")
# inner window
rect(48,180,1344,406,"bg",16,"border")
rect(58,190,1324,44,"surface",12,"border")
rect(70,201,22,22,"primary",7);text(81,217,"E",13,"text",700,"middle")
text(102,207,"Ethereal UI",13,"text",600);text(102,223,"Workspace / Analytics / Overview",11,"muted")
rect(1110,199,177,27,"popover",7,"border");icon(1118,205,"search");text(1140,217,"Quick search",11,"muted")
rect(1230,204,49,17,"border",4);text(1254,216,"Ctrl K",10,"muted",500,"middle")
circle(1304,212,14,"popover","border");text(1304,216,"WP",9,"text",600,"middle");circle(1314,222,4,"success","surface")
line(1331,213,1340,213,"muted",1.5);rect(1349,207,10,10,"surface",1,"muted");line(1366,207,1375,216,"muted",1.3);line(1375,207,1366,216,"muted",1.3)
# sidebar
rect(58,244,176,331,"surface",12)
text(73,270,"WORKSPACE",11,"subtle",600)
for j,label in enumerate(["Overview","Accounts","Controls","Menus & dialogs","Charts","Workflows","Components"]):
    y=280+j*30
    if j==0:rect(66,y,160,27,"border",7)
    icon(78,y+6,"layers" if j==2 else "file","primary" if j==0 else "muted")
    text(101,y+18,label,12,"text" if j==0 else "muted",600 if j==0 else 400)
# main overview metrics
text(250,266,"Analytics Overview",18,"text",600)
text(250,283,"Track activity, recurring revenue and workspace updates.",11,"muted")
button(1195,246,71,"Export");button(1274,246,98,"+ Report",True)
metrics=[
 ("Monthly revenue","$128,430","+14.2%","Compared to $112.4k last month",[12,18,17,24,28,32,42]),
 ("Subscribers","4,892","+8.4%","312 new trials converted",[8,16,12,24,31,34,40]),
 ("Net retention","118.6%","+2.1%","Enterprise cohort expansion",[8,14,18,21,27,32,40]),
 ("Logo churn","1.24%","−0.4%","Lowest in four quarters",[40,33,29,23,19,14,8]),
]
for i,(name,val,tr,desc,values) in enumerate(metrics):
    x=250+i*283;w=266
    rect(x,296,w,100,"surface",12,"border");text(x+13,314,name,12,"muted",500)
    text(x+13,340,val,23,"text",600);badge(x+13,348,tr,w=64)
    text(x+13,388,desc,10,"subtle");spark(values,x+w-84,338,70,31)
# Chart, quota
rect(250,408,742,163,"surface",12,"border")
text(264,428,"Revenue growth",13,"text",600);text(264,444,"Net settled subscription volume",10,"muted")
text(264,465,"$128,430",20,"text",600);badge(363,449,"+14.2%")
rect(811,418,165,26,"bg",7,"border");rect(814,421,48,20,"border",5);text(838,435,"Area",11,"text",600,"middle");text(885,435,"Bar",11,"muted",500,"middle");text(947,435,"7D",11,"muted",500,"middle")
samples=[39,46,43,53,49,63,57,70,64,74,70,88,81,92]
prior=[28,35,33,40,38,45,42,49,47,52,50,58,55,62]
for y in [477,501,525,549]:line(303,y,975,y,"border",1);text(294,y+3,str(round((549-y)/72*100))+"k",9,"subtle",400,"end")
d=path_for(samples,303,477,672,72,0,100);prev=path_for(prior,303,477,672,72,0,100)
add(f'<path d="{d}L975 549H303Z" fill="url(#area)"/><path d="{prev}" fill="none" stroke="{C["subtle"]}" stroke-width="1.7" stroke-dasharray="4 4"/><path d="{d}" fill="none" stroke="{C["primary"]}" stroke-width="2.4" stroke-linecap="round"/>')
for i,label in [(0,"Oct 05"),(4,"Oct 17"),(8,"Oct 29"),(13,"Nov 13")]:text(303+i*672/13,563,label,9,"muted",400,"middle")
rect(1008,408,364,163,"surface",12,"border")
text(1024,430,"Monthly API usage",13,"text",600);text(1024,447,"Resets in 9 days",11,"muted")
text(1024,477,"76.8%",24,"text",600);text(1356,473,"768k / 1M",12,"muted",500,"end")
rect(1024,489,332,8,"border",4);rect(1024,489,255,8,"primary",4)
text(1024,517,"Enterprise · 232k remaining",11,"muted")
line(1024,529,1356,529,"border");text(1024,549,"Recent activity",11,"text",600);circle(1035,562,4,"success");text(1046,565,"Revenue report · Review complete",10,"muted")
# Bottom left feature panel
overview_end=len(s);floating_start=len(s)
panel(28,622,682,350,"02  FLOATING WORKSPACE","Work across independent windows","A focused popout keeps local controls and navigation in context.")
rect(49,710,640,244,"bg",14,"border")
rect(60,724,618,39,"surface",10)
rect(71,733,20,20,"primary",6);text(81,748,"E",12,"text",700,"middle")
text(101,739,"Controls",13,"text",600);text(101,754,"Floating view / Controls",10,"muted")
rect(512,732,92,22,"popover",6,"border");icon(521,735,"search");text(542,747,"Search",10,"muted")
line(620,744,628,744,"muted",1.5);rect(636,739,10,10,"surface",1,"muted");line(655,739,664,748,"muted");line(664,739,655,748,"muted")
rect(60,774,347,168,"surface",11,"border");text(75,794,"Preview preferences",13,"text",600)
text(75,821,"Show color preview",12,"text",500);sw(297,808,True);rect(340,806,55,23,"popover",6,"border");text(367.5,821,"F8",11,"text",500,"middle")
line(75,836,392,836);text(75,854,"Preview opacity",11,"muted");text(392,854,"65%",11,"text",600,"end")
rect(75,865,317,5,"border",3);rect(75,865,206,5,"primary",3);circle(281,867.5,6,"text","primary")
text(75,893,"Preview density",11,"muted")
for x,label,active in [(82,"Compact",False),(182,"Comfortable",True),(307,"Spacious",False)]:
    circle(x,915,6,"popover","primary" if active else "muted")
    if active:circle(x,915,3,"primary")
    text(x+12,919,label,10,"text" if active else "muted",600 if active else 400)
rect(417,774,261,168,"surface",11,"border");text(432,794,"Developer palette",13,"text",600);text(432,811,"Live token preview",11,"muted")
for i,color in enumerate(["primary","purple","success","warning","danger"]):rect(432+i*46,823,38,23,color,5)
rect(432,856,231,28,"bg",7,"border");text(442,874,"Primary",11,"muted");text(652,874,"#3B82F6",11,"text",500,"end")
button(432,896,108,"Reset dark");button(548,896,115,"Apply color",True)
# Bottom right feature panel
floating_end=len(s);search_start=len(s)
panel(728,622,684,350,"03  SEARCH & PROFILE","Find actions, not just pages","Grouped command search and an identity-first account menu.")
# background and two native panels schematic
rect(748,710,644,244,"bg",14,"border")
rect(760,724,355,217,"popover",12,"border")
icon(773,738,"search");text(797,750,"Quick search",13,"text",600)
rect(1044,732,58,22,"border",5);text(1073,747,"Ctrl K",10,"muted",500,"middle")
line(760,762,1115,762)
text(772,781,"Controls",11,"muted",600);chevron(1097,777)
rect(766,787,343,35,"border",6);text(776,800,"Preview keybind",12,"text",600);text(776,814,"Controls › Base components › Preferences",9,"muted");chevron(1096,804)
text(772,838,"Workflows",11,"muted",600);chevron(1097,834)
text(776,855,"Agent workflow progress",12,"text",500);text(776,870,"Workflows › Agent workspace › Progress",9,"muted");chevron(1096,855)
line(760,888,1115,888);text(773,906,"↑ ↓ Navigate",10,"muted");text(890,906,"↵ Select",10,"muted");text(1000,906,"ESC Close",10,"muted")
text(772,928,"Named, searchable controls",11,"subtle")
rect(1126,724,254,217,"popover",12,"border")
circle(1153,749,16,"border");text(1153,753,"WP",11,"text",600,"middle");circle(1164,760,4,"success","popover")
text(1177,741,"Workspace preview",12,"text",600);text(1177,756,"Sample account",10,"muted");text(1177,770,"In this session",10,"success")
line(1138,782,1368,782);text(1140,798,"PREFERENCES",9,"subtle",600)
for i,(label,k) in enumerate([("Appearance","settings"),("Keyboard shortcuts","code"),("Session information","file")]):
    y=806+i*33
    if i==0:rect(1134,y,238,29,"border",7)
    icon(1143,y+7,k);text(1167,y+18,label,12,"text",500);chevron(1359,y+14)
search_end=len(s)
add('</g></svg>')
out=''.join(s)
path=P/'ethereal-v15-feature-gallery.svg';path.write_text(out)
ElementTree.parse(path)
print(path,len(out.encode()))

# Source-scoped individual panels, not full-document byte duplicates.
panels=[
 ("overview","Analytics Overview",28,88,1384,516,overview_start,overview_end),
 ("floating-workspace","Floating workspace",28,622,682,350,floating_start,floating_end),
 ("search-profile","Search and profile",728,622,684,350,search_start,search_end),
]
for name,title,x,y,w,h,a,b in panels:
    opener=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}" role="img" aria-labelledby="title desc"><title id="title">{title} — illustrated Ethereal V15 UI</title><desc id="desc">Original source-derived UI anatomy illustration, not a Roblox Studio screenshot.</desc>'
    defs=s[1] if name=="overview" else ""
    body=f'<g font-family="Inter,system-ui,-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#09090b"/>'
    body+="".join(s[a:b])
    body+=f'<text x="{x+w-20}" y="{y+27}" font-size="10.5" font-weight="600" text-anchor="end" fill="#a1a1aa">ILLUSTRATED PREVIEW · V15</text></g></svg>'
    # Use the actual gradient defs from the full document in the overview.
    if name=="overview":defs=next(item for item in s if item.startswith("<defs>"))
    outpath=P/f"ethereal-v15-{name}.svg"
    outpath.write_text(opener+defs+body)
    ElementTree.parse(outpath)
    print(outpath,len(outpath.read_bytes()))
