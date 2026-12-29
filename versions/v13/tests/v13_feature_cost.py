"""Exact V12/V13 feature-specific structural counts; native inset geometry is separate QA."""
from pathlib import Path
import subprocess,tempfile,hashlib,sys,xml.etree.ElementTree as E
base=Path(__file__).resolve().parent.parent
old=(base.parent/'v12'/'EtherealUI.luau').read_text()
new=(base/'EtherealUI.luau').read_text()
print('versions',hashlib.sha256(old.encode()).hexdigest(),hashlib.sha256(new.encode()).hexdigest(),flush=True)
body=r'''
for _,version in ipairs({"V12","V13"}) do
 local host=Instance.new("Folder")
 local ui=versions[version].new({Parent=host,ReducedMotion=true})
 ui.screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
 ui.overlay.AbsoluteSize=Vector2.new(733,313)
 local dialog=ui:Modal(ui.canvas,{Title="Export",Width=360,Height=200})
 local b=ui:GetMetrics()
 local count=#host:GetDescendants()
 for i=1,20 do
   dialog:Open();drain();assert(dialog:IsOpen())
   local opened=ui:GetMetrics()
   assert((host:FindFirstChild("EtherealModalBackdrop")~=nil)==(version=="V13"));if i==1 then print("modal",version,opened.CreatedInstances-b.CreatedInstances,#host:GetDescendants()-count,opened.Connections-b.Connections,host:FindFirstChild("EtherealModalBackdrop")~=nil) end
   dialog:Close();drain()
   assert(#host:GetDescendants()==count and ui:GetMetrics().Connections==b.Connections)
 end
 print("modal_retained",version,#host:GetDescendants()-count,ui:GetMetrics().Connections-b.Connections,ui:GetMetrics().CreatedInstances-b.CreatedInstances)
 for _,feature in ipairs({"OTPInput","NumberInput","NumberEnhanced"}) do
   local start=ui:GetMetrics()
   local opts=feature=="OTPInput" and {Length=6,Value="012345"} or {Value=1234.5}
   if feature=="NumberEnhanced" then opts.Currency="USD";opts.Currencies={"USD","EUR"};opts.Presets={100,500,1000,5000} end
   local h=ui:Create(feature=="NumberEnhanced" and "NumberInput" or feature,ui.canvas,opts);drain()
   local finish=ui:GetMetrics()
   print("control",version,feature,finish.CreatedInstances-start.CreatedInstances,finish.Connections-start.Connections)
   h:Destroy();drain()
   assert(ui:GetMetrics().LiveInstances==start.LiveInstances and ui:GetMetrics().Connections==start.Connections)
 end
 ui:Destroy();drain();assert(#host:GetDescendants()==0)
end
'''
setup=r'''local gs=game:GetService("GuiService")
local topbar=signal()
gs.GetPropertyChangedSignal=function(_,key) assert(key=="TopbarInset");return topbar end
gs.GetInsetArea=function(_,mode)
 if mode==Enum.ScreenInsets.None then return {Min=Vector2.new(-59,-58),Max=Vector2.new(792,334)} end
 return {Min=Vector2.new(0,0),Max=Vector2.new(733,313)}
end
local originalGetService=game.GetService
game.GetService=function(self,name) if name=="GuiService" then return gs end return originalGetService(self,name) end
'''
src=(base/'tests/engine_mock.luau').read_text()+"\n"+setup+"\nlocal versions={V12=(function()\n"+old+"\nend)(), V13=(function()\n"+new+"\nend)()}\n"+body
with tempfile.TemporaryDirectory() as d:
 f=Path(d)/'feature_cost.luau';f.write_text(src)
 subprocess.run([(sys.argv[1] if len(sys.argv)>1 else 'luau'),str(f)],check=True)
