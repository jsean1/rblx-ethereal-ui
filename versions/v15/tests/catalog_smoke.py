"""Run: python3 tests/catalog_smoke.py /path/to/luau. Checks the reference navigation against native feature exports, not prop-level parity."""
from pathlib import Path
import json, subprocess, tempfile, sys, re
root=Path(__file__).resolve().parents[1]
sections={"components":[], "charts":[], "blocks":[], "templates":[]}
for line in (root/'QA.md').read_text().splitlines():
 match=re.match(r"^\*\*(?:\d+ )?(?:base )?(components|charts|blocks|templates)(?: \(\d+\))?:\*\* (.*)$",line,re.I)
 if match: sections[match.group(1).lower()]=match.group(2).rstrip(".").split(", ")
aliases={'executive-analytics':'AnalyticsDashboard','control-tower':'CustomerDirectory','ai-agent-workspace':'AIAgentCommandCenter','crm-pipeline':'CRMDealPipeline','fintech-trading-desk':'FintechTradingDesk','otp-input':'OTPInput','ai-chat-thread':'AIChatThread','textarea':'Textarea'}
assert [len(x) for x in sections.values()]==[58,12,22,6]
js=['local game={GetService=function() return {} end};local UDim2={new=function() end};local exports={}']
for module in ('Controls','Display','Overlays','Charts','Blocks'):
 js.append('do local mod=(function()\n'+(root/(module+'.luau')).read_text()+'\nend)(); for k,v in mod do assert(type(v)=="function");exports[k:lower()]=v end end')
for items in sections.values():
 for slug in items:
  key=aliases.get(slug,''.join(x.capitalize() for x in slug.split('-')))
  js.append('assert(exports['+json.dumps(key.lower())+'],"missing '+key+'")')
js.append('print("98 reference routes map to callable feature-module exports; not a prop or renderer test")')
with tempfile.TemporaryDirectory() as tmp:
 script=Path(tmp)/'catalog.luau';script.write_text('\n'.join(js))
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(script)],check=True)
