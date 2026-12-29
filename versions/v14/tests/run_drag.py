"""Use standard structural mock, adding signal arguments and stable input service locally."""
import pathlib,sys,tempfile,subprocess
base=pathlib.Path(__file__).resolve().parent
mock=(base/'engine_mock.luau').read_text()
# Old fixture used no event arguments; new fixture can preserve arguments.
mock=mock.replace("Fire=function()for c,f in subs do if c.Connected then f() end end end","Fire=function(_,...)for c,f in subs do if c.Connected then f(...) end end end")
mock=mock.replace("Fire=function(_,...)for c,f in subs do if c.Connected then f(...) end end end","Fire=function(_,...)local copy=table.clone(subs);for c,f in copy do if c.Connected then f(...) end end end")
mock=mock.replace('local methods={}', 'local methods={}\nfunction methods:CaptureFocus() self._focused=true end\nfunction methods:IsFocused() return self._focused==true end\nfunction methods:ReleaseFocus() self._focused=false end')
mock+="\nlocal oldGetService=game.GetService\nlocal stableUIS=oldGetService(game,'UserInputService')\nstableUIS.WindowFocusReleased=signal()\nfunction game:GetService(n) if n=='UserInputService' then return stableUIS end;return oldGetService(self,n) end\n"
with tempfile.TemporaryDirectory() as d:
    f=pathlib.Path(d)/'run.luau'
    f.write_text(mock+'\nlocal UI=(function()\n'+(base.parent/'EtherealUI.luau').read_text()+'\nend)()\n'+(base/'drag_body.luau').read_text())
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)
