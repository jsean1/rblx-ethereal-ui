"""Matched standalone Luau mock benchmark, same options and layout per revision."""
import pathlib, sys, tempfile, subprocess
p=pathlib.Path(__file__).resolve().parent
exe=sys.argv[1] if len(sys.argv)>1 else "luau"
sources=[pathlib.Path(sys.argv[2]) if len(sys.argv)>2 else p.parent.parent/"v11"/"Charts.luau", p.parent/"Charts.luau"]
mock=(p/"engine_mock.luau").read_text()
helpers=(p/"chart_geometry_body.luau").read_text().split("local cases,geometry=0,0")[0]
body=r'''
local scenarios={
 {"BarChart",{Data={Series={{Name="Actual",Data={68,82,89,74,79,95}},{Name="Target",Data={72,85,90,78,82,96}}}}}},
 {"DepthChart",{Data={Bids={{label="100",value=12},{label="99",value=29},{label="98",value=52}},Asks={{label="101",value=15},{label="102",value=24},{label="103",value=41}}}}},
 {"GaugeChart",{Data={92},Unit="%"}},
 {"FunnelChart",{Data={{label="Visitors",value=1000},{label="Trial",value=420},{label="Won",value=50}}}},
}
for _,fixture in ipairs(scenarios) do
 local creation,hoverDelta,builds,hovers=0,0,{},{}
 for trial=1,7 do
  local c=ctxNew();local host=Instance.new("Frame");host.Visible=true
  local start=os.clock();local handle=Charts[fixture[1]](c,host,fixture[2]);resize(handle,410,180)
  builds[trial]=(os.clock()-start)*1000
  creation=c.created
  start=os.clock()
  for i=1,10000 do handle:HoverAt((i*13)%410,(i*7)%180) end
  hovers[trial]=(os.clock()-start)*1000/10000
  hoverDelta=c.created-creation
  handle:Destroy()
 end
 table.sort(builds);table.sort(hovers)
 print(string.format("%s: %d creates, median mount %.4fms, median 10000-move %.4fms/update, +%d creates",fixture[1],creation,builds[4],hovers[4],hoverDelta))
end
'''
with tempfile.TemporaryDirectory() as d:
    for src in sources:
        print(src.parent.name,flush=True)
        f=pathlib.Path(d)/"run.luau"
        f.write_text(mock+"\nlocal Charts=(function()\n"+src.read_text()+"\nend)()\n"+helpers+"\n"+body)
        subprocess.run([exe,str(f)],check=True)
