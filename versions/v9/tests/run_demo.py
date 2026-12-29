import pathlib,sys,tempfile,subprocess
base=pathlib.Path(__file__).resolve().parent; project=base.parent
demo=(project/'Demo.client.luau').read_text().split('-- Review-only startup evidence:')[0].replace('local ReplicatedStorage=game:GetService("ReplicatedStorage")\nlocal UI=require(ReplicatedStorage:WaitForChild("EtherealUI"))\n','').replace('UI.new({Theme="Dark",Name="EtherealShowcase"})','UI.new({Theme="Dark",Name="EtherealShowcase",Parent=host})')
ext='''\nlocal lazyElapsed=0;for i=1,#win.Tabs do local tabStart=os.clock();assert(win:SelectTab(i));drain();if i==4 then lazyElapsed=(os.clock()-tabStart)*1000 end end\nassert(#win.Tabs==6);local container=win.Selected.Content;local failures={}
local charts=win.Tabs[4];assert(win:SelectTab(4));drain();local mount=charts.Content:FindFirstChild("ChartPreviewMount");assert(mount and charts.ChartSelector,"missing chart preview or selector")
assert(mount:GetAttribute("ChartType")=="AreaChart","default chart missing")
local lazyCount=#charts.Content:GetDescendants()
local chartNames={"AreaChart","BarChart","LineChart","DonutChart","RadialChart","HeatmapChart","CandlestickChart","DepthChart","RadarChart","GaugeChart","TreemapChart"}
for _,name in ipairs(chartNames) do
 local prior=charts.ChartPreview.Root
 assert(charts:SelectChart(name));drain()
 assert(mount:GetAttribute("ChartType")==name and charts.ChartSelector:GetValue()==name,"wrong chart selection "..name)
 if prior~=charts.ChartPreview.Root then assert(prior.Parent==nil,"previous chart remained mounted: "..name) end
 assert(charts.ChartPreview.Root.Parent==mount,"wrong chart mount")
 local mounted=0;for _,child in ipairs(mount:GetChildren()) do if child:IsA("GuiObject") then mounted+=1 end end
 assert(mounted==1,"multiple chart previews mounted")
end
assert(not charts:SelectChart("FunnelChart"),"hidden chart should not be selectable in showcase")
assert(charts:SelectChart("AreaChart"));drain()
local baseline=ui:frame(charts.Content,{Name="EagerComparison"});local eagerStart=os.clock()
for _,name in ipairs(chartNames) do local opt=componentOptions(name);opt.Height=opt.Height or 360;ui:Create(name,baseline,opt) end;drain()
local eagerElapsed=(os.clock()-eagerStart)*1000
local eagerCount=#baseline:GetDescendants();baseline:Destroy();drain()
print(string.format("Chart selector PASS: 11 chart types; lazy tab (header/selector + 1 preview) %d descendants (%.2f ms) vs eager 11 previews %d descendants (%.2f ms); headless mock, differing workloads",lazyCount,lazyElapsed,eagerCount,eagerElapsed))
local controls=win.Tabs[2];assert(win:SelectTab(2));drain()
local multi=controls.MultiSelect
assert(multi and controls.MultiSelectSummary and #multi:GetValue()==2,"controls multi-select initial state missing")
multi:ToggleValue("engineering");drain()
assert(#multi:GetValue()==3 and controls.MultiSelectSummary.Text:find("Engineering",1,true),"multi-select live summary did not update")
multi:ToggleValue("archived");drain()
assert(not table.find(multi:GetValue(),"archived"),"disabled workspace accepted")
multi:ToggleValue("customer");multi:ToggleValue("finance");drain()
assert(#multi:GetValue()==4,"selection limit not enforced")
multi:Open();drain();assert(multi:IsOpen(),"multi-select did not open")
multi:SetQuery("design");drain();multi:Close();assert(not multi:IsOpen(),"multi-select did not close")
multi:Clear();drain();assert(#multi:GetValue()==0 and controls.MultiSelectSummary.Text=="No workspaces selected","clear did not update summary")
assert(win:SelectTab(3));drain();local menus=win.Tabs[3]
assert(menus.MultiSelect and #menus.MultiSelect:GetValue()==1 and menus.MultiSelect:GetValue()[1]=="engineering","menu filter state not independent")
print("Multi-select showcase PASS: independent values, live summary, disabled/limit, query/open/close, clear")
assert(win:SelectTab(2));drain()
assert(controls.LauncherInput and controls.LauncherStatus,"launcher settings not shown")
assert(controls:ApplyLauncherImage("12345678"),"numeric asset ID rejected")
assert(win._restoreImage=="rbxassetid://12345678","image not persisted to window")
assert(not controls:ApplyLauncherImage("https://example.com/image.png"),"external URL accepted")
assert(win._restoreImage=="rbxassetid://12345678","invalid image changed prior choice")
assert(controls:ResetLauncherImage() and win._restoreImage=="","reset did not restore native icon")
print("Launcher settings PASS: asset ID, rejected external URL, reset")
local menu=win.Tabs[3];assert(win:SelectTab(3));drain()
assert(menu.SettingsDrawer and menu.ReportInfo and menu.AuthorInfo,"settings or compact info demo missing")
menu.ReportInfo:Open();drain();assert(menu.ReportInfo:IsOpen() and menu.ReportInfo:IsPinned(),"info icon failed to pin")
menu.ReportInfo:Close();assert(not menu.ReportInfo:IsOpen(),"info icon did not close")
menu.SettingsDrawer:Open();drain();assert(menu.SettingsDrawer:IsOpen() and menu.DrawerSettings,"settings drawer did not mount controls")
local settings=menu.DrawerSettings
settings.Compact:SetValue(true);settings.Motion:SetValue(true);drain()
assert(win.Collapsed and ui.ReducedMotion and controls.CompactSetting:GetValue()==true and controls.MotionSetting:GetValue()==true,"drawer settings did not update actual UI and control state")
menu.SettingsDrawer:Close();menu.SettingsDrawer:Open();drain()
settings=menu.DrawerSettings;assert(settings.Compact:GetValue()==true and settings.Motion:GetValue()==true,"settings did not persist while closing/reopening")
settings.Reset.Root.Activated:Fire();drain();assert(not win.Collapsed and not ui.ReducedMotion,"reset appearance callback failed")
menu.SettingsDrawer:Close()
print("Settings drawer / InfoTip showcase PASS: pinned details, actual UI state, persistence and Reset")
assert(not controls.Content:FindFirstChild("ButtonActionStatus",true),"stray status exists before style actions")
-- Select:SetValue is intentionally silent. Exercise the actual option
-- activation to prove the showcase's OnChanged callback rather than assume
-- that programmatic initialization emits a user action.
assert(win:SelectTab(2));drain()
controls.WorkspaceRole:Open();drain()
assert(controls.WorkspaceRole:IsOpen(),"workspace role popup did not open")
local roleOption
for _,node in ipairs(ui.overlay:GetDescendants()) do
 if node:IsA("TextLabel") and node.Text=="Editor" and node.Parent and node.Parent:IsA("TextButton") then roleOption=node.Parent;break end
end
assert(roleOption,"workspace Editor option missing")
roleOption.Activated:Fire();drain()
assert(controls.WorkspaceRole:GetValue()=="editor" and controls.WorkspaceRoleValue=="editor","role selection callback did not record Editor")
assert(not controls:WorkspaceAction("unknown"),"invalid workspace action accepted")
local function clickStyle(variant)
 assert(win:SelectTab(2));drain()
 assert(controls.StyleButtons[variant],"missing style button "..variant)
 controls.StyleButtons[variant].Root.Activated:Fire();drain()
end
clickStyle("secondary");assert(controls.RefreshCount==1,"refresh action did not execute")
clickStyle("outline");assert(activeDialog and activeDialog:IsOpen(),"export action did not open dialog");activeDialog:Close()
clickStyle("ghost");assert(activeDialog and activeDialog:IsOpen(),"details action did not open dialog");activeDialog:Close()
local function confirmDialog(text)
 local confirm
 for _,node in ipairs(ui.overlay:GetDescendants()) do if node:IsA("TextButton") and node.Text==text then confirm=node;break end end
 assert(confirm,"confirmation button not found: "..text);confirm.Activated:Fire();drain()
end
local pc=controls.PreviewControls;local linked=controls.LinkedPreview
assert(pc and linked,"linked preview controls missing")
pc.Visibility:SetValue(false);assert(not linked.Root.Visible,"preview checkbox did not hide")
pc.Visibility:SetValue(true);assert(linked.Root.Visible,"preview checkbox did not restore")
pc.Opacity:SetValue(25);assert(math.abs(linked.Swatch.BackgroundTransparency-.75)<.001,"opacity slider did not update swatch")
pc.Density:SetValue("Compact");assert(linked.Root.Size.Y.Offset==44 and linked.Title.Text=="Compact preview","density control did not resize")
pc.Range:SetValue("7 days");assert(linked.Range.Text=="7 days","range control did not update preview")
pc.Color:SetValue("#ff8800");local col=linked.Swatch.BackgroundColor3;assert(math.abs(col.R-1)<.001 and math.abs(col.G-136/255)<.001 and math.abs(col.B)<.001,"color picker did not update swatch")
pc.Rating:SetValue(4.5);assert(pc.Rating:GetValue()==4.5,"rating half-star failed")
assert(controls:WorkspaceAction("Edit") and activeDialog:IsOpen() and controls.WorkspaceEditField,"workspace edit did not open")
controls.WorkspaceEditField:SetValue("Demo Workspace");confirmDialog("Save");assert(controls.WorkspaceName:GetValue()=="Demo Workspace","workspace rename failed")
assert(controls:WorkspaceAction("Duplicate") and #controls.WorkspaceCopies==1 and controls.WorkspaceName:GetValue()=="Demo Workspace (copy)","workspace duplicate failed")
assert(controls:WorkspaceAction("Archive") and activeDialog:IsOpen());confirmDialog("Archive")
assert(controls.WorkspaceArchived and controls.WorkspaceName:GetValue()=="Demo Workspace (copy) (archived)","workspace archive failed")
print("Linked controls and workspace action PASS: actual preview, half-star, edit/save, duplicate, archive")
clickStyle("destructive");assert(activeDialog:IsOpen());confirmDialog("Archive");assert(controls.SampleArchived,"archive callback did not update sample")
clickStyle("primary");assert(win.Selected==win.Tabs[1] and activeDialog:IsOpen(),"draft action did not navigate and open")
confirmDialog("Create draft");assert(#win.Tabs[1].Drafts==1,"draft confirmation did not create local record")
clickStyle("glow");assert(win.Selected==win.Tabs[5],"workflow button did not navigate")
assert(not controls.Content:FindFirstChild("ButtonActionStatus",true),"persistent status leaked after actions")
print("Button variants showcase PASS: refresh, export, details, archive, create and review")
local work=win.Tabs[5];assert(win:SelectTab(5));drain()
assert(work.Workflow and work.Composer and work.Notifications,"workflow handles missing")
assert(work.TokenUsage and work.Board and work.WorkflowColumns and work.WorkflowAside,"workflow widget and geometry handles missing")
local board=work.Board;local originalBoardCount=#board:GetItems()
assert(board:Add({Id="v9-qa",Title="Local QA sample",Column="To do"}),"task add failed")
assert(board:Move("v9-qa","Done"),"task move failed")
local moved=false;for _,item in ipairs(board:GetItems()) do if item.Id=="v9-qa" and item.Column=="Done" then moved=true end end
assert(moved and board:Remove("v9-qa") and #board:GetItems()==originalBoardCount,"task move or removal did not alter model")
print("Workflow task widget PASS: added, moved, removed actual local record")

local flow=work.Workflow;flow:SetPaused(true)
assert(flow:Inspect(1));drain();local preview=flow.Root:FindFirstChild("WorkflowPreview",true);assert(preview and preview.Visible and preview:FindFirstChild("SampleArtifact",true),"native document preview missing")
local old=preview:FindFirstChild("SampleArtifact",true);assert(flow:Inspect(1));assert(preview:FindFirstChild("SampleArtifact",true)==old,"same stage preview recreated")
assert(flow:Inspect(3));drain();assert(old.Parent==nil and preview:FindFirstChild("SampleArtifact",true),"old illustration not cleaned")
flow:SetDetailExpanded(true);assert(flow.DetailExpanded)
local oldCount=flow.StageCount;work.Composer.Input.Text="Inspect the local sample dashboard";work.Composer:Submit();drain()
assert(work.LastPrompt=="Inspect the local sample dashboard" and flow.StageCount==oldCount+1 and not flow.Paused,"submit did not queue local review")
assert(work.Composer.Input.Text=="","composer input not cleared")
local gotNotification=false;for _,d in ipairs(work.Notifications.Root:GetDescendants()) do if d.Text=="Request #1 queued locally" then gotNotification=true end end
assert(gotNotification,"local notification missing")
print("Workflow demo PASS: native preview switch, expanded details, local submit, added stage, resume and notification")
assert(win:SelectTab(6));drain()
local gallery=win.Tabs[6];local same=gallery:SelectComponent("MultiSelect");drain()
same:ToggleValue("dev");local sameRoot=same.Root
assert(gallery:SelectComponent("MultiSelect").Root==sameRoot and table.find(same:GetValue(),"dev"),"same gallery selection rebuilt or lost state")
assert(gallery:SelectComponent("Button").Root~=sameRoot and sameRoot.Parent==nil,"switching gallery type failed cleanup")
print("Gallery same-selection reuse PASS: state retained, different selection disposes old preview")
for _,name in ipairs(ui:GetComponents()) do local ok,result=pcall(function() local h=ui:Create(name,container,componentOptions(name));drain();h:Destroy();drain() end);if not ok then table.insert(failures,name..": "..tostring(result)) end end
assert(#failures==0,table.concat(failures,"\\n"));print("All component gallery examples mounted and destroyed");ui:Destroy();drain();assert(#host:GetDescendants()==0);print("Demo PASS: all six showcase tabs constructed and cleaned up")'''
with tempfile.TemporaryDirectory() as d:
 f=pathlib.Path(d)/'run.luau';f.write_text((base/'engine_mock.luau').read_text()+'\nlocal UI=(function()\n'+(project/'EtherealUI.luau').read_text()+'\nend)()\nlocal host=Instance.new("Folder")\n'+demo+ext)
 subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(f)],check=True)
