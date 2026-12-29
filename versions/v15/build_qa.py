from pathlib import Path
from xml.etree import ElementTree as ET
p=Path(__file__).resolve().parent
base=p/'Ethereal_Showcase.rbxlx'
root=ET.parse(base)
source=root.findall(".//ProtectedString")[-1]
source.text='print("ETHEREAL_QA_BEGIN")\n'+(p/'Demo.client.luau').read_text()+'\n'+(p/'StudioQA.client.luau').read_text()
out=p/'Ethereal_V15_StudioQA.rbxlx'
root.write(out,encoding='utf-8',xml_declaration=True)
assert ET.parse(out).findall(".//ProtectedString")[-1].text==source.text
print(out.name,out.stat().st_size)
