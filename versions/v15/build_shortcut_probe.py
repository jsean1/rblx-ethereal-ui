"""Optional separate Roblox Studio place for a user-approved physical shortcut retest."""
from pathlib import Path
from xml.etree import ElementTree as ET
import hashlib
p=Path(__file__).resolve().parent
base=p/'Ethereal_Showcase.rbxlx'
root=ET.parse(base)
module=root.find(".//Item[@class='ModuleScript']/Properties/ProtectedString")
local=root.find(".//Item[@class='LocalScript']/Properties/ProtectedString")
assert module.text==(p/'EtherealUI.luau').read_text()
assert local.text==(p/'Demo.client.luau').read_text()
local.text+='\n'+(p/'ShortcutProbe.client.luau').read_text()
out=p/'Ethereal_V15_ShortcutProbe.rbxlx'
root.write(out,encoding='utf-8',xml_declaration=True)
verified=ET.parse(out)
assert verified.find(".//Item[@class='ModuleScript']/Properties/ProtectedString").text==module.text
assert verified.find(".//Item[@class='LocalScript']/Properties/ProtectedString").text==local.text
print(out.name,out.stat().st_size,hashlib.sha256(out.read_bytes()).hexdigest())
