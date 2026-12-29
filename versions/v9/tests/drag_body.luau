-- Structural regression for mouse/touch event lifecycle and clamp math.
-- Geometry is a controlled fixture, not Roblox engine layout.
local host=Instance.new("Folder")
local ui=UI.new({Parent=host,Theme="Dark",ReducedMotion=true})
local win=ui:CreateWindow({MaxSize=Vector2.new(900,700)})
local root=win.Root
ui.canvas.AbsolutePosition=Vector2.new(40,20)
ui.canvas.AbsoluteSize=Vector2.new(1000,800)
root.AbsolutePosition=Vector2.new(240,220)
root.AbsoluteSize=Vector2.new(560,380)
-- Toolbar reservations are derived from the actual parent width. The
-- fixture checks allocations, not native text rasterization.
local header=root:FindFirstChild("TopBar");local heading=header:FindFirstChild("WindowTitle")
local breadcrumb=header:FindFirstChild("WindowBreadcrumb")
assert(header.Size.Y.Offset==56 and breadcrumb.TextSize==12)
for _,width in ipairs({480,648,650,900,1240,2400}) do
 root.AbsoluteSize=Vector2.new(width,380);root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
 local hw=width+header.Size.X.Offset
 local right=heading.Position.X.Offset+heading.Size.X.Scale*hw+heading.Size.X.Offset
 local toolbar=if width<650 then header:FindFirstChild("Profile").Position.X.Offset+hw else win.Search.Root.Position.X.Offset+hw
 assert(right<=toolbar-8+1e-8,"title allocation overlaps toolbar")
 assert(win.Search.Root.Visible==(width>=650))
end
root.AbsoluteSize=Vector2.new(560,380);root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
-- Native icon selection color and reduced-motion preference are tested
-- independently of viewport input handling.
local temp=ui:CreateWindow()
local first=temp:AddTab({Title="Home",IconName="home"})
local second=temp:AddTab({Title="Charts",IconName="chart"})
local function iconTone(tab,expected)
 local found=false
 for _,piece in ipairs(tab.IconObject:GetDescendants()) do
  if piece:IsA("UIStroke") then assert(piece.Color==expected);found=true
  elseif piece:IsA("Frame") and piece.BackgroundTransparency==0 then assert(piece.BackgroundColor3==expected);found=true end
 end
 assert(found)
end
iconTone(first,ui.tokens.Primary);iconTone(second,ui.tokens.Muted)
temp:SelectTab(second);iconTone(first,ui.tokens.Muted);iconTone(second,ui.tokens.Primary)
first.Button.MouseEnter:Fire();iconTone(first,ui.tokens.Text);first.Button.MouseLeave:Fire();iconTone(first,ui.tokens.Muted)
temp:Destroy()
local oldService=game.GetService
function game:GetService(n)
 if n=="GuiService" then return {ReducedMotionEnabled=true} end
 return oldService(self,n)
end
local implicit=UI.new({Parent=host});assert(implicit.ReducedMotion);implicit:Destroy()
local explicit=UI.new({Parent=host,ReducedMotion=false});assert(not explicit.ReducedMotion);explicit:Destroy()
local force=UI.new({Parent=host,ReducedMotion=true});assert(force.ReducedMotion);force:Destroy()
game.GetService=oldService
local UIS=game:GetService("UserInputService")
local ty=Enum.UserInputType
local function input(t,x,y) return {UserInputType=t,Position=Vector2.new(x,y),KeyCode=Enum.KeyCode.Unknown} end
local function expect(x,y,msg)
 local px=root.Position.X.Offset+root.Position.X.Scale*ui.canvas.AbsoluteSize.X
 local py=root.Position.Y.Offset+root.Position.Y.Scale*ui.canvas.AbsoluteSize.Y
 assert(px==x and py==y,(msg or "position")..": "..px..","..py)
end
win:MoveTo(-100,10000);expect(288,602,"clamp direct")
local down=input(ty.MouseButton1,300,280)
win.DragHandle.InputBegan:Fire(down)
UIS.InputChanged:Fire(input(ty.MouseMovement,400,330));expect(580,440,"mouse delta")
UIS.InputChanged:Fire(input(ty.MouseMovement,10000,-10000));expect(712,198,"mouse clamp")
UIS.InputEnded:Fire(down)
UIS.InputChanged:Fire(input(ty.MouseMovement,450,350));expect(712,198,"mouse release")
local touch=input(ty.Touch,300,280)
win.DragHandle.InputBegan:Fire(touch)
UIS.InputChanged:Fire(input(ty.Touch,400,330));expect(712,198,"ignore other finger")
touch.Position=Vector2.new(320,300)
UIS.InputChanged:Fire(touch);expect(500,410,"capture matching finger")
UIS.WindowFocusReleased:Fire()
touch.Position=Vector2.new(340,320)
UIS.InputChanged:Fire(touch);expect(500,410,"focus release")
-- Resize from the original upper-left anchor by mouse delta.
win.ResizeHandle.InputBegan:Fire(down)
UIS.InputChanged:Fire(input(ty.MouseMovement,400,330))
assert(root.Size.X.Offset==660 and root.Size.Y.Offset==430,"resize delta")
expect(530,415,"resize center")
UIS.InputEnded:Fire(down)
local sx,sy=root.Size.X.Offset,root.Size.Y.Offset
UIS.InputChanged:Fire(input(ty.MouseMovement,900,900));assert(root.Size.X.Offset==sx and root.Size.Y.Offset==sy,"resize release")

-- All four invisible corner hit areas preserve the opposite corner while
-- resizing in both axes. Controlled geometry reflects the mock's no-layout limit.
local corners={{"TopLeft",-1,-1},{"TopRight",1,-1},{"BottomLeft",-1,1},{"BottomRight",1,1}}
local function resetWindow()
 root.Size=UDim2.fromOffset(560,380);root.AbsoluteSize=Vector2.new(560,380)
 root.Position=UDim2.fromOffset(480,390);root.AbsolutePosition=Vector2.new(240,220)
end
local function actualEdges()
 local w,h=root.Size.X.Offset,root.Size.Y.Offset
 local x,y=root.Position.X.Offset,root.Position.Y.Offset
 return x-w/2,y-h/2,x+w/2,y+h/2
end
for _,corner in ipairs(corners) do
 local name,xsign,ysign=corner[1],corner[2],corner[3]
 local grip=assert(win.ResizeHandles[name],"missing corner "..name)
 assert(grip.Active and grip.Visible and grip.Text=="" and grip.BackgroundTransparency==1,"corner not invisible/interactive "..name)
 resetWindow()
 local left,top,right,bottom=actualEdges()
 local mouse=input(ty.MouseButton1,300,300)
 grip.InputBegan:Fire(mouse)
 UIS.InputChanged:Fire(input(ty.MouseMovement,300+100*xsign,300+50*ysign))
 local l,t,r,bottomNow=actualEdges()
 assert(root.Size.X.Offset==660 and root.Size.Y.Offset==430,"expand direction "..name)
 assert((xsign<0 and r==right or xsign>0 and l==left) and (ysign<0 and bottomNow==bottom or ysign>0 and t==top),"opposite corner moved "..name)
 UIS.InputEnded:Fire(mouse)
 local frozen=root.Size
 UIS.InputChanged:Fire(input(ty.MouseMovement,900,900))
 assert(root.Size==frozen,"resize continued after mouse release "..name)
 -- Move the corner inward beyond the minimum and prove the usable bounds.
 resetWindow()
 grip.InputBegan:Fire(mouse)
 UIS.InputChanged:Fire(input(ty.MouseMovement,300-1200*xsign,300-1200*ysign))
 assert(root.Size.X.Offset==480 and root.Size.Y.Offset==340,"minimum dimensions "..name)
 l,t,r,bottomNow=actualEdges()
 assert((xsign<0 and r==right or xsign>0 and l==left) and (ysign<0 and bottomNow==bottom or ysign>0 and t==top),"minimum changed opposite corner "..name)
 UIS.InputEnded:Fire(mouse)
 resetWindow()
 grip.InputBegan:Fire(mouse)
 UIS.InputChanged:Fire(input(ty.MouseMovement,300+1500*xsign,300+1500*ysign))
 l,t,r,bottomNow=actualEdges()
 assert(l>=8 and t>=8 and r<=992 and bottomNow<=792,"corner escaped viewport "..name)
 assert(root.Size.X.Offset<=900 and root.Size.Y.Offset<=700,"caller maximum ignored "..name)
 UIS.InputEnded:Fire(mouse)
end
assert(win.ResizeHandle==win.ResizeHandles.BottomRight,"legacy corner alias")
resetWindow()
local fingerCorner=input(ty.Touch,300,300)
win.ResizeHandles.TopLeft.InputBegan:Fire(fingerCorner)
win.ResizeHandles.BottomRight.InputBegan:Fire(input(ty.Touch,600,600))
local frozen=root.Size
UIS.InputChanged:Fire(input(ty.Touch,200,250));assert(root.Size==frozen,"unrelated finger resized")
fingerCorner.Position=Vector2.new(200,250);UIS.InputChanged:Fire(fingerCorner)
assert(root.Size.X.Offset==660 and root.Size.Y.Offset==430,"touch corner capture failed")
UIS.InputEnded:Fire(input(ty.Touch,200,250))
fingerCorner.Position=Vector2.new(180,230);UIS.InputChanged:Fire(fingerCorner)
assert(root.Size.X.Offset==680 and root.Size.Y.Offset==450,"unrelated finger ended capture")
UIS.WindowFocusReleased:Fire()
frozen=root.Size;fingerCorner.Position=Vector2.new(160,210);UIS.InputChanged:Fire(fingerCorner)
assert(root.Size==frozen,"resize continued after focus loss")
print("Four-corner mock PASS: expand/min/clamp, opposite anchors, release and touch capture")
-- A viewport resize changes the edge coordinate system and must stop capture;
-- hiding the window also releases the current pointer gesture.
resetWindow()
win.ResizeHandles.TopLeft.InputBegan:Fire(down)
ui.canvas.AbsoluteSize=Vector2.new(850,650);ui.canvas:GetPropertyChangedSignal("AbsoluteSize"):Fire()
local stoppedSize,stoppedPos=root.Size,root.Position
UIS.InputChanged:Fire(input(ty.MouseMovement,100,100))
assert(root.Size==stoppedSize and root.Position==stoppedPos,"viewport change left stale resize capture")
ui.canvas.AbsoluteSize=Vector2.new(1000,800);resetWindow()
win.DragHandle.InputBegan:Fire(down)
win:SetVisible(false);stoppedSize,stoppedPos=root.Size,root.Position
UIS.InputChanged:Fire(input(ty.MouseMovement,500,500))
assert(root.Size==stoppedSize and root.Position==stoppedPos,"hidden window followed stale drag")
win:SetVisible(true);resetWindow()
win:SetMinimized(true)
local minimizedIcon=win.Launcher
win.RestoreButton.InputBegan:Fire(down)
win:SetVisible(false);local frozenIcon=minimizedIcon.Position
UIS.InputChanged:Fire(input(ty.MouseMovement,700,700))
assert(minimizedIcon.Position==frozenIcon,"hidden launcher followed stale drag")
win:SetVisible(true);win:SetMinimized(false);resetWindow()
print("Gesture cancellation PASS: viewport changed, window hidden, launcher hidden")


-- Maximize/restore uses available viewport, even with explicit normal MaxSize.
resetWindow()
local normalSize,normalPos=root.Size,root.Position
assert(win.SetMaximized and win.MaximizeButton,"maximize API/control missing")
win:SetMaximized(true)
assert(win.Maximized and root.Size.X.Offset==984 and root.Size.Y.Offset==784,"maximize must fill viewport")
expect(500,400,"maximize center")
root.AbsoluteSize=Vector2.new(984,784);root.AbsolutePosition=Vector2.new(48,28)
local beforeMaxResize=root.Size
win.ResizeHandles.TopLeft.InputBegan:Fire(down)
UIS.InputChanged:Fire(input(ty.MouseMovement,450,450))
UIS.InputEnded:Fire(down)
assert(root.Size==beforeMaxResize,"maximized window resized through grip")
win:SetMinimized(true);assert(win.Maximized and win.Minimized and not root.Visible and win.Launcher.Visible)
ui.canvas.AbsoluteSize=Vector2.new(800,600);ui.canvas:GetPropertyChangedSignal("AbsoluteSize"):Fire()
win:SetMinimized(false);assert(win.Maximized and root.Visible and not win.Launcher.Visible)
assert(root.Size.X.Offset==784 and root.Size.Y.Offset==584,"maximized restore failed to adapt viewport")
expect(400,300,"restored maximized center")
root.AbsoluteSize=Vector2.new(784,584);root.AbsolutePosition=Vector2.new(48,28)
win:SetMaximized(false)
assert(not win.Maximized and root.Size==normalSize and root.Position==normalPos,"normal geometry failed exact restoration")
ui.canvas.AbsoluteSize=Vector2.new(1000,800);resetWindow()
win:SetMaximized(true)
root.AbsoluteSize=Vector2.new(984,784);root.AbsolutePosition=Vector2.new(48,28)
ui.canvas.AbsoluteSize=Vector2.new(500,350);ui.canvas:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(root.Size.X.Offset==484 and root.Size.Y.Offset==334,"maximized viewport shrink")
expect(250,175,"maximized viewport center")
root.AbsoluteSize=Vector2.new(484,334);root.AbsolutePosition=Vector2.new(48,28)
win:SetMaximized(false)
assert(not win.Maximized and root.Size.X.Offset==484 and root.Size.Y.Offset==334,"restore clamps to smaller viewport")
expect(250,175,"restore viewport clamp center")
ui.canvas.AbsoluteSize=Vector2.new(1000,800);resetWindow()
print("Maximize mock PASS: safe viewport fill, min-from-max, no corner resize, unchanged and smaller viewport restore")
-- Verify controls restore live token, not old hover color after token rebinding.
local b=ui:Button(root,{Text="Hover",Variant="outline"})
local btn=b.Root;local origFont=btn.Font
btn.MouseEnter:Fire();assert(btn.BackgroundColor3==ui.tokens.Hover and btn.Font==origFont,"hover paint")
ui:bind(btn,"BackgroundColor3","Elevated")
btn.SelectionGained:Fire();btn.MouseLeave:Fire();assert(btn.BackgroundColor3==ui.tokens.Hover,"focus remains")
btn.SelectionLost:Fire();assert(btn.BackgroundColor3==ui.tokens.Elevated and btn.Font==origFont,"hover restores newest token")
-- Direct-action feedback adopts the upstream hover opacity and uses
-- temporary native release listeners without changing Activated semantics.
local press=ui:button(root,"Press",{Size=UDim2.fromOffset(100,32)},"Primary")
ui:PressFeedback(press);ui:PressFeedback(press) -- idempotent
local initial=press.BackgroundColor3
local originalSize=press.Size
press.MouseEnter:Fire()
local hover=press.BackgroundColor3
assert(ui:_hoverColor("Primary",ui.tokens.Primary)==hover,"same hover token should reuse cached value")
local newCard=Color3.new(.2,.2,.2);local oldCard=ui.tokens.Surface
ui.tokens.Surface=newCard
local changed=ui:_hoverColor("Primary",ui.tokens.Primary);assert(changed.R~=hover.R,"surface token rebind must invalidate cache")
ui.tokens.Surface=oldCard
assert(math.abs(ui:_hoverColor("Primary",ui.tokens.Primary).R-hover.R)<1e-9)
assert(hover.R<initial.R and hover.G<initial.G and hover.B<initial.B,"primary hover should darken to /90")
local clickCount=0;ui:connect(press,press.Activated,function() clickCount+=1 end)
local contact=input(ty.MouseButton1,300,280)
press.InputBegan:Fire(contact);assert(press.BackgroundColor3.B<hover.B and ui._activePress and clickCount==0,"press visual only")
UIS.InputEnded:Fire(contact);assert(not ui._activePress and math.abs(press.BackgroundColor3.B-hover.B)<1e-9 and clickCount==0)
press.Activated:Fire(contact);assert(clickCount==1 and press.Size==originalSize)
press.MouseLeave:Fire();assert(press.BackgroundColor3==initial)
local f=input(ty.Touch,310,290);press.InputBegan:Fire(f);assert(ui._activePress)
UIS.InputEnded:Fire(input(ty.Touch,310,290));assert(ui._activePress,"unrelated touch did not own release")
UIS.InputEnded:Fire(f);assert(not ui._activePress)
press.InputBegan:Fire(contact);assert(ui._activePress);press.Active=false;press:GetPropertyChangedSignal("Active"):Fire();assert(not ui._activePress and press.BackgroundColor3==initial)
press.Active=true;press.InputBegan:Fire(contact);assert(ui._activePress);press:Destroy();assert(not ui._activePress,"destroy cleans gesture")
local ghost=ui:button(root,"Ghost",{BackgroundTransparency=1},"Surface");ghost.MouseEnter:Fire();assert(ghost.BackgroundTransparency==0 and (ghost.BackgroundColor3==ui.tokens.Accent or ghost.BackgroundColor3==ui.tokens.Hover))
ghost.MouseLeave:Fire();assert(ghost.BackgroundTransparency==1);ghost:Destroy()
-- A slider captures only its own pointer, quantizes, and stops after mouse release.
local slider=ui:Slider(root,{Title="Slider",Min=0,Max=10,Step=2,Value=2})
local rail
for _,obj in ipairs(slider.Root:GetChildren()) do if obj.ClassName=="TextButton" then rail=obj end end
assert(rail,"slider rail")
local track=rail:FindFirstChildOfClass("Frame")
track.AbsolutePosition=Vector2.new(100,100);track.AbsoluteSize=Vector2.new(100,6)
local d=input(ty.MouseButton1,140,100)
rail.InputBegan:Fire(d);assert(slider:GetValue()==4,"slider click")
UIS.InputChanged:Fire(input(ty.MouseMovement,175,100));assert(slider:GetValue()==8,"slider quantization")
UIS.InputEnded:Fire(d)
UIS.InputChanged:Fire(input(ty.MouseMovement,120,100));assert(slider:GetValue()==8,"slider release")
rail.InputBegan:Fire(d)
UIS.WindowFocusReleased:Fire()
local previous=slider:GetValue()
UIS.InputChanged:Fire(input(ty.MouseMovement,195,100));assert(slider:GetValue()==previous,"slider focus loss")
local disabled=ui:Slider(root,{Disabled=true,Min=0,Max=10,Value=2})
local disabledRail=disabled.Root:FindFirstChildOfClass("TextButton")
assert(not disabledRail.Active and not disabledRail.Selectable)
disabledRail.InputBegan:Fire(d);assert(disabled:GetValue()==2)
-- Selected keyboard listener, with no global handling when unselected.
rail.SelectionGained:Fire()
UIS.InputBegan:Fire({KeyCode=Enum.KeyCode.End});assert(slider:GetValue()==10)
UIS.InputBegan:Fire({KeyCode=Enum.KeyCode.Left});assert(slider:GetValue()==8)
UIS.InputBegan:Fire({KeyCode=Enum.KeyCode.Home});assert(slider:GetValue()==0)
rail.SelectionLost:Fire()
UIS.InputBegan:Fire({KeyCode=Enum.KeyCode.Right});assert(slider:GetValue()==0,"unselected slider ignores keys")
-- Touch drag pauses its nearest scrolling ancestor and restores it.
local scroll=Instance.new("ScrollingFrame");scroll.Parent=root;scroll.ScrollingEnabled=true
local ts=ui:Slider(scroll,{Min=0,Max=10,Value=0})
local tr=ts.Root:FindFirstChildOfClass("TextButton");local tt=tr:FindFirstChildOfClass("Frame")
tt.AbsolutePosition=Vector2.new(100,100);tt.AbsoluteSize=Vector2.new(100,6)
local finger=input(ty.Touch,150,100)
tr.InputBegan:Fire(finger);assert(not scroll.ScrollingEnabled and ts:GetValue()==5)
finger.Position=Vector2.new(165,100);UIS.InputChanged:Fire(finger);assert(ts:GetValue()==7)
UIS.InputEnded:Fire(finger);assert(scroll.ScrollingEnabled,"touch restores scrolling")
scroll.ScrollingEnabled=false
tr.InputBegan:Fire(finger);UIS.WindowFocusReleased:Fire();assert(not scroll.ScrollingEnabled,"preserve initially disabled scrolling")
-- Explicit false options and bounded tag widths are valid.
local choices=ui:SegmentedControl(root,{Options={{Label="No",Value=false},{Label="Yes",Value=true}},Value=false})
assert(choices:GetValue()==false);choices:SetValue(true);assert(choices:GetValue()==true);choices:SetValue(false);assert(choices:GetValue()==false)
local tags=ui:TagInput(root,{Value={"Design","Luau"}})
local strip=tags.Root:FindFirstChildOfClass("ScrollingFrame")
local chipCount=0
for _,child in ipairs(strip:GetChildren()) do if child.ClassName=="TextButton" then chipCount+=1;assert(child.Size.X.Offset>=50 and child.Size.X.Offset<=240) end end
assert(chipCount==2)
-- A reduced viewport clamps a dragged or resized window.
root.Size=UDim2.fromOffset(660,430);root.AbsoluteSize=Vector2.new(660,430)
root.Position=UDim2.fromOffset(530,415)
ui.canvas.AbsoluteSize=Vector2.new(500,350)
ui.canvas:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(root.Size.X.Offset==484 and root.Size.Y.Offset==334,"viewport size clamp")
expect(250,175,"viewport center clamp")
ui.canvas.AbsoluteSize=Vector2.new(1000,800)

-- Launcher mock pointer tests. The mocked engine intentionally does not
-- resolve AbsolutePosition/Size; assertions target capture and state only.
root.AbsoluteSize=Vector2.new(root.Size.X.Offset,root.Size.Y.Offset)
win:MoveTo(500,400)
local expandedSize,expandedPosition=root.Size,root.Position
win:SetMinimized(true)
assert(win.Launcher.Visible and not root.Visible,"minimizes to icon")
assert(win.Launcher.Size.X.Offset==48 and win.Launcher.Size.Y.Offset==48)
local icon=win.Launcher
local start=icon.Position
win.RestoreButton.InputBegan:Fire(down)
UIS.InputChanged:Fire(input(ty.MouseMovement,301,281))
assert(icon.Position==start,"tiny movement must not drag")
UIS.InputEnded:Fire(down)
win.RestoreButton.Activated:Fire(down)
assert(root.Visible and not icon.Visible and not win.Minimized,"tap-to-restore")
win:SetMinimized(true)
win.RestoreButton.InputBegan:Fire(down)
UIS.InputChanged:Fire(input(ty.MouseMovement,500,500))
assert(icon.Position~=start,"drag launcher")
UIS.InputEnded:Fire(down)
win.RestoreButton.Activated:Fire(down)
assert(win.Minimized,"drag release must not restore")
win.RestoreButton.InputBegan:Fire(down)
UIS.InputEnded:Fire(down)
win.RestoreButton.Activated:Fire(down)
assert(root.Visible and not win.Minimized,"second click restores")
assert(root.Size==expandedSize and root.Position==expandedPosition,"restores previous window geometry")
print("Launcher mock PASS: click, drag suppression, restore geometry")
-- Caller image uses an immutable, transparent ImageButton; no hover tooltip.
assert(win:SetRestoreImage(123456789))
win:SetMinimized(true)
assert(win.RestoreButton.ClassName=="ImageButton" and win.RestoreButton.Image=="rbxassetid://123456789")
assert(win.RestoreButton.AutoButtonColor==false and win.RestoreButton.BackgroundTransparency==1)
assert(not icon:FindFirstChild("RestoreTooltip"))
local old=win.RestoreButton.Image;win.RestoreButton.MouseEnter:Fire();win.RestoreButton.MouseLeave:Fire()
assert(win.RestoreButton.Image==old and win.RestoreButton.BackgroundTransparency==1)
assert(not win:SetRestoreImage("https://example.invalid/logo.png") and win.RestoreButton.Image==old)
assert(win:SetRestoreImage(nil) and win.RestoreButton.Image=="" and win._launcherTile.Visible)
win:SetMinimized(false)
print("Custom restore image PASS: asset ID, stable hover, no tooltip, rejected external URL, fallback")

-- Destroying an active gesture prevents subsequent movement on obsolete GUI.
win.DragHandle.InputBegan:Fire(down)
win:Destroy();drain()
local saved=root.Position
UIS.InputChanged:Fire(input(ty.MouseMovement,900,900));assert(root.Position==saved,"destroy disconnect")
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("Drag PASS: mouse delta/clamp/release, touch capture/focus release, resize delta/release, hover restore, slider quantize/release/focus loss/disabled, keyboard focus, touch scroll restoration, false options, tag width, destroy")
