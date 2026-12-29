"""V14 opt-in feature cost; exact source, structural only, no native input."""
from pathlib import Path
import tempfile,subprocess,hashlib,sys
base=Path(__file__).resolve().parent.parent
src=(base/'EtherealUI.luau').read_text()
print('V14 module',hashlib.sha256(src.encode()).hexdigest(),len(src.encode()),flush=True)
mock=(base/'tests/engine_mock.luau').read_text()
mock=mock.replace('local methods={}', 'local methods={}\nfunction methods:CaptureFocus() self._focused=true end\nfunction methods:IsFocused() return self._focused==true end\nfunction methods:ReleaseFocus() self._focused=false end')
mock+='''
local oldGet=game.GetService
local UIS=oldGet(game,"UserInputService")
UIS.WindowFocusReleased=signal()
UIS.TextBoxFocused=signal()
function UIS:IsKeyDown() return false end
function UIS:GetFocusedTextBox() return nil end
local gui=oldGet(game,"GuiService")
function game:GetService(name) if name=="UserInputService" then return UIS elseif name=="GuiService" then return gui end return oldGet(self,name) end
'''
body=r'''
local function now() return os.clock()*1000 end
local function metric(ui) local m=ui:GetMetrics();return {m.CreatedInstances,m.LiveInstances,m.Connections,m.ThemeWrites} end
local function difference(a,b) return a[1]-b[1],a[2]-b[2],a[3]-b[3],a[4]-b[4] end
local function run(mode)
 local enabled=mode=="keybind" or mode=="combined"
 local floating=mode=="popout" or mode=="combined"
 local parent=Instance.new("Folder");local ui=UI.new({Parent=parent,ReducedMotion=true})
 local win=ui:CreateWindow({Title="V14 feature cost",LoadAvatar=false,Popouts=floating})
 local keys={}
 local first
 for i=1,6 do
  local tab=win:AddTab({Title="Page "..i,Build=function(t)
   for j=1,24 do
    local opt={Title="Toggle "..j}
    if enabled then opt.Keybind={Value=string.char(64+j)} end
    local ctrl=ui:Switch(t.Content,opt)
    if ctrl.Keybind then keys[j]=ctrl.Keybind end
   end
  end})
  if i==1 then first=tab end
 end
 drain()
 local start=metric(ui)
 print("initial",mode,start[1],start[2],start[3])
 if enabled then
  assert(#keys==24 and ui.Root:FindFirstChild("KeybindRouter"))
  local duplicate=0;for _,node in ipairs(ui.Root:GetChildren()) do if node.Name=="KeybindRouter" then duplicate+=1 end end
  assert(duplicate==1)
  local t=now()
  for i=1,60 do local k=keys[(i-1)%24+1];assert(k:BeginCapture());drain();assert(k:CancelCapture());drain() end
  local captureEnd=metric(ui);print("capture",now()-t,difference(captureEnd,start));assert(captureEnd[1]==start[1] and captureEnd[2]==start[2] and captureEnd[3]==start[3])
 end
 local before=metric(ui);local t=now()
 for i=1,40 do assert(ui:SetPalette({Primary=i%2==0 and "#335577" or "#8855aa",Surface=i%2==0 and "#1a1a1c" or "#222226"})) end
 local painted=metric(ui);print("palette",mode,now()-t,difference(painted,before));assert(painted[1]==before[1] and painted[2]==before[2] and painted[3]==before[3])
 local t=now();for i=1,100 do assert(ui:SetPalette({Primary="#335577",Surface="#1a1a1c"})) end
 local noop=metric(ui);print("palette_noop",mode,now()-t,difference(noop,painted));assert(noop[4]==painted[4] and noop[1]==painted[1] and noop[3]==painted[3])
 ui:ResetPalette();drain()
 if floating then
  local tab=win:AddTab({Title="Popout fixture",Build=function(t) ui:Button(t.Content,{Text="Cold source button"}) end,BuildPopout=function(t) for i=1,24 do ui:Button(t.Content,{Text="Independent "..i}) end end})
  assert(not tab.Built)
  local initial=metric(ui)
  local tick=now();local child,view=tab:PopOut();drain();local opened=metric(ui)
  assert(child and view and not tab.Built);print("popout_open",now()-tick,difference(opened,initial))
  for i=1,20 do assert(tab:PopOut()==child);drain() end
  local reused=metric(ui);assert(reused[1]==opened[1] and reused[3]==opened[3])
  child:Destroy();drain();local closed=metric(ui);print("popout_close",difference(closed,initial));assert(closed[2]==initial[2] and closed[3]==initial[3] and not tab.Built)
 end
 ui:Destroy();drain();assert(#parent:GetDescendants()==0)
end
run("plain");run("keybind");run("popout");run("combined");print("V14 feature-cost structural PASS")
'''
with tempfile.TemporaryDirectory() as d:
 f=Path(d)/'cost.luau';f.write_text(mock+'\nlocal UI=(function()\n'+src+'\nend)()\n'+body)
 subprocess.run([(sys.argv[1] if len(sys.argv)>1 else 'luau'),str(f)],check=True)
