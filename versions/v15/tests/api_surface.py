"""Optional: python3 tests/api_surface.py /path/to/luau /path/to/Roblox-API-Dump.json. Tests enum spellings and properties written during mock startup (not property types)."""
from pathlib import Path
import json,re,sys,tempfile,subprocess
base=Path(__file__).resolve().parent;source=(base.parent/'EtherealUI.luau').read_text()
api=json.loads(Path(sys.argv[2]).read_text())
classes={c["Name"]:c for c in api['Classes']}
enums={e['Name']:{i['Name'] for i in e['Items']} for e in api['Enums']}
errors=[]
for cl,el in sorted(set(re.findall(r'\bEnum\.(\w+)\.(\w+)',source))):
 if el not in enums.get(cl,()):errors.append('Unknown enum '+cl+'.'+el)
if errors:raise ValueError(errors)
def flatten(n):
 c=classes[n];superc=c['Superclass'];return {m['Name'] for m in c['Members']} | (flatten(superc) if superc in classes else set())
schema='local allowed={}\n'
for n in re.findall(r'"([A-Z]\w*)"',source)+['Folder']:
 if n in classes:schema+='allowed['+json.dumps(n)+']={'+','.join('['+json.dumps(p)+']=true' for p in sorted(flatten(n)))+'}\n'
mock=(base/'engine_mock.luau').read_text().replace('if k~="Parent" then rawset(t,k,v);return end','if k~="Parent" then assert(k:sub(1,1)=="_" or allowed[t.ClassName][k],t.ClassName.." has no "..k);rawset(t,k,v);return end')
s=schema+mock+'\nlocal UI=(function()\n'+source+'\nend)()\n'+(base/'bench_body.luau').read_text().split('local results=')[0]
with tempfile.TemporaryDirectory() as d:
 p=Path(d)/'check.luau';p.write_text(s);subprocess.run([sys.argv[1],str(p)],check=True)
print('Enum names and modeled first-write property names match supplied API dump')
