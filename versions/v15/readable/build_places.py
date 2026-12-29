"""Generate two minimal Roblox XML place files from the exact Luau sources.
These are openable test-place inputs, not a claim that Studio ran on this host."""
from pathlib import Path
from xml.etree.ElementTree import Element,SubElement,tostring,parse
p=Path(__file__).resolve().parent
def prop(parent,kind,name,value):
    x=SubElement(parent,kind,name=name)
    x.text=str(value)
    return x
def item(parent,klass,ref,name):
    inst=SubElement(parent,"Item",{"class":klass,"referent":ref})
    props=SubElement(inst,"Properties")
    prop(props,"string","Name",name)
    return inst,props
def vector(q,name,x,y,z):
    a=SubElement(q,"Vector3",name=name)
    for k,v in zip("XYZ",(x,y,z)): SubElement(a,k).text=str(v)
def cframe(q,x,y,z):
    a=SubElement(q,"CoordinateFrame",name="CFrame")
    for k,v in zip("XYZ",(x,y,z)):SubElement(a,k).text=str(v)
    for i in range(3):
        for j in range(3):SubElement(a,f"R{i}{j}").text="1" if i==j else "0"
def place(filename,scriptfile):
    root=Element("roblox",{"version":"4"})
    SubElement(root,"External").text="null";SubElement(root,"External").text="nil"
    workspace,_=item(root,"Workspace","RBX001","Workspace")
    floor,fp=item(workspace,"Part","RBX002","Baseplate")
    prop(fp,"bool","Anchored","true");vector(fp,"Size",256,1,256);cframe(fp,0,-.5,0)
    sp,spc=item(workspace,"SpawnLocation","RBX003","SpawnLocation")
    prop(spc,"bool","Anchored","true");vector(spc,"Size",6,1,6);cframe(spc,0,.5,0)
    rep,_=item(root,"ReplicatedStorage","RBX004","ReplicatedStorage")
    _,module=item(rep,"ModuleScript","RBX005","EtherealUI")
    prop(module,"ProtectedString","Source",(p/"EtherealUI.luau").read_text())
    starter,_=item(root,"StarterPlayer","RBX006","StarterPlayer")
    scripts,_=item(starter,"StarterPlayerScripts","RBX007","StarterPlayerScripts")
    _,local=item(scripts,"LocalScript","RBX008",scriptfile.split(".")[0])
    prop(local,"bool","Disabled","false")
    prop(local,"ProtectedString","Source",(p/scriptfile).read_text())
    dst=p/filename;dst.write_bytes(b'<?xml version="1.0" encoding="utf-8"?>\n'+tostring(root,encoding="utf-8"))
    parsed=parse(dst)
    sources=[n.text for n in parsed.findall(".//ProtectedString")]
    assert sources==[(p/"EtherealUI.luau").read_text(),(p/scriptfile).read_text()]
    print(filename,dst.stat().st_size,"bytes; XML and exact source roundtrip PASS")
place("Ethereal_Showcase.rbxlx","Demo.client.luau")
place("Ethereal_Benchmark.rbxlx","Benchmark.client.luau")
