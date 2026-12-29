-- Registry, native construction and rotated-piece mathematical bounds.
local host=Instance.new("Folder")
local ui=UI.new({Parent=host,Theme="Dark",ReducedMotion=true})
local page=ui:frame(ui.canvas,{Size=UDim2.fromOffset(400,400)},"Surface")
local before=#host:GetDescendants()
local icons=ui:GetIcons()
assert(#icons==35 and not ui:HasIcon("missing-icon"))
icons[1]="mutated";assert(ui:GetIcons()[1]~="mutated")
assert(#host:GetDescendants()==before,"metadata allocated GUI")
local distinct={}
local maxPieces=0
for _,name in ipairs(ui:GetIcons()) do
 assert(ui:HasIcon(name))
 local obj=ui:_icon(page,name,UDim2.fromOffset(0,0),"Text")
 assert(obj.Name=="Icon_"..name and obj.Size.X.Offset==16 and obj.Size.Y.Offset==16 and obj.BackgroundTransparency==1)
 local signature={}
 local pieces=0
 for _,v in ipairs(obj:GetChildren()) do
  if v:IsA("Frame") then
   pieces+=1
   assert(not v.Active)
   local x,y,w,h=v.Position.X.Offset,v.Position.Y.Offset,v.Size.X.Offset,v.Size.Y.Offset
   local theta=math.rad(v.Rotation or 0)
   local ex=(math.abs(math.cos(theta))*w+math.abs(math.sin(theta))*h)*.5
   local ey=(math.abs(math.sin(theta))*w+math.abs(math.cos(theta))*h)*.5
   local cx,cy=x+w*.5,y+h*.5
   assert(cx-ex>=-.001 and cy-ey>=-.001 and cx+ex<=16.001 and cy+ey<=16.001,"icon bounds "..name)
   table.insert(signature,string.format("%.3f %.3f %.3f %.3f %.3f",x,y,w,h,theta))
  end
 end
 assert(pieces>0 and pieces<=12,"native icon piece count "..name)
 maxPieces=math.max(maxPieces,pieces)
 local key=table.concat(signature,";")
 assert(not distinct[key] or (name=="settings" and distinct[key]=="controls"),"duplicate icon geometry "..name)
 distinct[key]=name
 obj:Destroy()
 local b=ui:Button(page,{Text="Sample",Icon=name,Width=120})
 assert(b.Root:FindFirstChild("Icon_"..name,true),"button icon missing "..name)
 b:Destroy()
end
local fallback=ui:Button(page,{Text="Sample",Icon="custom-glyph"})
assert(not fallback.Root:FindFirstChild("Icon_custom-glyph",true))
fallback:Destroy()
local win=ui:CreateWindow({Title="Icons"})
local tab=win:AddTab({Title="Terminal",IconName="terminal"})
assert(tab.IconObject.Name=="Icon_terminal")
local unknown=win:AddTab({Title="Unknown",IconName="not-catalog"})
assert(unknown.IconObject and #unknown.IconObject:GetChildren()==1)
win:Destroy()
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("V10 icon catalog PASS: 35 requested button/native geometries, 34 distinct designs, rotated bounds, max "..maxPieces.." native pieces, metadata-only lookup and cleanup")
