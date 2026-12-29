"""Matched standalone Luau mock benchmark, same options and layout per revision."""
import pathlib, sys, tempfile, subprocess
p=pathlib.Path(__file__).resolve().parent
exe=sys.argv[1] if len(sys.argv)>1 else "luau"
sources=[pathlib.Path(sys.argv[2]) if len(sys.argv)>2 else p.parent.parent/"v10"/"Charts.luau", p.parent/"Charts.luau"]
mock=(p/"engine_mock.luau").read_text()
helpers=(p/"chart_geometry_body.luau").read_text().split("local cases,geometry=0,0")[0]
body=r'''
local scenarios={
 {"DonutChart",{Data={{label="A",value=5860},{label="B",value=3240},{label="C",value=2180},{label="D",value=1200}}}},
 {"RadialChart",{Data={{label="A",value=82},{label="B",value=64},{label="C",value=47}},Max=100}},
 {"RadarChart",{Axes={"Reasoning","Coding","Math","Speed","Safety"},Series={{Name="A",Data={95,82,71,63,55}},{Name="B",Data={85,72,61,53,45}}}}},
 {"HeatmapChart",{Data={{0,1,2,3},{4,5,6,7},{8,9,10,11}},RowLabels={"Mon","Tue","Wed"},ColumnLabels={"06","12","18","24"}}},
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
