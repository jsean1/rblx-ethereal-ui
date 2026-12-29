"""V13 showcase vs V14, exact embedded source hash, same workload both engines."""
from pathlib import Path
import argparse,hashlib,subprocess,tempfile
import xml.etree.ElementTree as E
base=Path(__file__).resolve().parent.parent
parser=argparse.ArgumentParser()
parser.add_argument("--luau",default="luau")
parser.add_argument("--rounds",type=int,default=40)
parser.add_argument("--interaction-rounds",type=int,default=20)
parser.add_argument("--only-interactions",action="store_true")
parser.add_argument("--native-place",action="store_true")
args=parser.parse_args()
v13path=base.parent/"v13"/"EtherealUI.luau"
v13=v13path.read_text()
v14=(base/"EtherealUI.luau").read_text()
for name,src in [("V13",v13),("V14",v14)]:
 print(name,"sha256",hashlib.sha256(src.encode()).hexdigest(),"bytes",len(src.encode()),flush=True)
body=(base/"tests/paired_bench_body.luau").read_text()
if args.only_interactions:
 body=body.replace('{"buttons","dashboard","registration120","buttons_eager","dashboard_eager","popup_cycles","chart_switch"}','{"popup_cycles","chart_switch"}')
if args.native_place:
 root=E.parse(base/"Ethereal_Showcase.rbxlx")
 rep=root.find(".//Item[@class='ReplicatedStorage']")
 mod=rep.find("./Item[@class='ModuleScript']")
 mod.find("./Properties/string[@name='Name']").text="EtherealV13"
 mod.find("./Properties/ProtectedString").text=v13
 import copy
 v14mod=copy.deepcopy(mod);v14mod.set("referent","RBX099")
 v14mod.find("./Properties/string[@name='Name']").text="EtherealV14"
 v14mod.find("./Properties/ProtectedString").text=v14;rep.append(v14mod)
 native_header="""local Players=game:GetService("Players")
local RS=game:GetService("RunService")
assert(RS:IsStudio())
local Rep=game:GetService("ReplicatedStorage")
local parent=Players.LocalPlayer:WaitForChild("PlayerGui")
local versions={V13=require(Rep:WaitForChild("EtherealV13")),V14=require(Rep:WaitForChild("EtherealV14"))}
local native=true
local rounds=12
local interactionRounds=12
local function settle() for _=1,3 do RS.Heartbeat:Wait() end;RS.PreRender:Wait() end
local function cleanup() RS.Heartbeat:Wait();assert(not parent:FindFirstChild("EtherealStudioUI"),"retained benchmark mount") end
"""
 hashes="print(\"ETHEREAL_PAIR_SOURCE\", \"V13\", \""+hashlib.sha256(v13.encode()).hexdigest()+"\", \"V14\", \""+hashlib.sha256(v14.encode()).hexdigest()+"\")\n"
 root.find(".//Item[@class='LocalScript']/Properties/ProtectedString").text=native_header+hashes+body
 dest=base/"Ethereal_V14_Paired_Benchmark.rbxlx"
 root.write(dest,encoding="utf-8",xml_declaration=True)
 assert [n.text for n in E.parse(dest).findall(".//Item[@class='ModuleScript']/Properties/ProtectedString")]==[v13,v14]
 print("Native paired benchmark place exact source roundtrip PASS",dest.name)
else:
 mock=(base/"tests/engine_mock.luau").read_text()
 # Strict FontWeight enum: Black is invalid; Roblox exposes Heavy.
 strict="""local validFontWeight={Thin="Thin",ExtraLight="ExtraLight",Light="Light",Regular="Regular",Medium="Medium",SemiBold="SemiBold",Bold="Bold",ExtraBold="ExtraBold",Heavy="Heavy"}
Enum.FontWeight=setmetatable({}, {__index=function(_,k) assert(validFontWeight[k],"Invalid FontWeight "..tostring(k));return validFontWeight[k] end})
local Font={fromId=function(id,weight,style) assert(id==12187365364);assert(validFontWeight[weight]);return {Family="rbxassetid://"..id,Weight=weight,Style=style} end}
"""
 source=mock+"\n"+strict+"\nlocal versions={V13=(function()\n"+v13+"\nend)(),V14=(function()\n"+v14+"\nend)()}\n"
 source+="local parent=Instance.new('Folder');local native=false;local rounds="+str(args.rounds)+"\nlocal interactionRounds="+str(args.interaction_rounds)+"\nlocal function settle() drain() end\nlocal function cleanup() drain();assert(#parent:GetDescendants()==0,'retained descendants') end\n"
 # Test real font fallback path with a strict enum and all known legacy roles.
 source+="local probe=versions.V14.new({Parent=parent});for _,role in ipairs({Enum.Font.Gotham,Enum.Font.GothamMedium,Enum.Font.GothamBold,Enum.Font.GothamBlack,\"SemiBold\"}) do local a=probe:text(probe.canvas,'Probe',{Font=role});assert(a.FontFace and a.FontFace.Family=='rbxassetid://12187365364','Inter role not assigned') end;local semi=probe:text(probe.canvas,'Weight',{Font='SemiBold'});assert(semi.FontFace.Weight=='SemiBold');probe:Destroy();cleanup();print('STRICT_FONT_PASS')\n"+body
 with tempfile.TemporaryDirectory() as d:
  f=Path(d)/"paired.luau";f.write_text(source);subprocess.run([args.luau,str(f)],check=True)
