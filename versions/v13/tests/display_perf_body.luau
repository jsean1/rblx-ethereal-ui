-- Same deterministic structural fixture for before/after. Not engine/GPU timings.
local host=Instance.new("Folder")
local ui=UI.new({Parent=host,ReducedMotion=true})
local columns,rows={},{}
for i=1,12 do columns[i]={Label="Column "..i,Weight=i%3+1} end
for row=1,30 do
 local record={}
 for i=1,12 do record[i]=(if row%2==0 then "needle" else "other").." "..row.." / "..i end
 rows[row]=record
end
local start=ui:GetMetrics()
local tableView=ui:Table(ui.canvas,{Columns=columns,Rows=rows,Sortable=false})
drain()
local mounted=ui:GetMetrics()
assert(tableView.VisibleCount==30)
print(string.format("readonly table: created %d live %d connected %d",mounted.CreatedInstances-start.CreatedInstances,mounted.LiveInstances-start.LiveInstances,mounted.Connections-start.Connections))
tableView:SetQuery("needle");drain()
assert(tableView.VisibleCount==15)
local filtered=ui:GetMetrics()
for _=1,12 do tableView:SetQuery("NEEDLE") end
drain();assert(tableView.VisibleCount==15)
local repeated=ui:GetMetrics()
print(string.format("12 identical normalized filters: created %d live delta %d",repeated.CreatedInstances-filtered.CreatedInstances,repeated.LiveInstances-filtered.LiveInstances))
local button=ui:button(ui.canvas,"Primary",{},"Primary")
local beforeColors=colorAllocations
for _=1,2000 do button.MouseEnter:Fire();button.MouseLeave:Fire() end
print(string.format("2000 semantic hover pairs: Color3.new calls %d",colorAllocations-beforeColors))
local hover=ui:_hoverColor("Primary",ui.tokens.Primary)
local startPress=colorAllocations
for _=1,2000 do
 local color=ui:_hoverColor("Primary",ui.tokens.Primary,true)
 assert(color.B<hover.B)
end
print(string.format("2000 pressed color resolutions: Color3.new calls %d",colorAllocations-startPress))
ui:Destroy();drain();assert(#host:GetDescendants()==0)
