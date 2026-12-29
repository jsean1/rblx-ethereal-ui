"""Structural V14 multiwindow focus, shortcut dispatch, and floating-tab tests."""
from pathlib import Path
import sys,subprocess,tempfile
base=Path(__file__).resolve().parent
mock=(base/"engine_mock.luau").read_text()
mock=mock.replace('local methods={}', 'local methods={}\nfunction methods:CaptureFocus() self._focused=true end\nfunction methods:IsFocused() return self._focused==true end\nfunction methods:ReleaseFocus() self._focused=false end')
mock+='''
local originalGet=game.GetService
local UIS=originalGet(game,"UserInputService")
UIS.WindowFocusReleased=signal()
function UIS:IsKeyDown() return false end
function UIS:GetFocusedTextBox() return self.focused end
local gui=originalGet(game,"GuiService")
function game:GetService(name)
 if name=="UserInputService" then return UIS elseif name=="GuiService" then return gui end
 return originalGet(self,name)
end
'''
with tempfile.TemporaryDirectory() as d:
 f=Path(d)/"popout.luau"
 f.write_text(mock+"\nlocal UI=(function()\n"+(base.parent/"EtherealUI.luau").read_text()+"\nend)()\n"+(base/"popout_body.luau").read_text())
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau",str(f)],check=True)
