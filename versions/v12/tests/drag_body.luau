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
local search=win.Search.Root;local trigger=win.Search.Trigger;local profile=header:FindFirstChild("Profile")
local function span(obj,hw)
 local width=obj.Size.X.Scale*hw+obj.Size.X.Offset
 local anchor=obj.AnchorPoint and obj.AnchorPoint.X or 0
 local position=obj.Position or UDim2.new();local x=position.X.Scale*hw+position.X.Offset-anchor*width
 return x,x+width
end
for _,width in ipairs({240,280,320,400,480,520,534,648,650,900,1240,2400}) do
 root.AbsoluteSize=Vector2.new(width,380);root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
 local hw=width+header.Size.X.Offset
 local left,right=span(search,hw)
 local _,titleRight=span(heading,hw);local _,subtitleRight=span(breadcrumb,hw)
 local profileLeft=span(profile,hw);local _,leftDrag=span(win.DragHandle,hw)
 assert(search.Visible,"visible ancestry retained for keyboard accelerator")
 if win._searchMode=="hidden" then
  assert(width<=280 and search.Size.X.Offset==0 and search.Size.Y.Offset==0 and not trigger.Active and not trigger.Selectable and search.ClipsDescendants)
  assert(titleRight<=profileLeft-8 and subtitleRight<=profileLeft-8 and leftDrag<=profileLeft-8)
 else
  assert(trigger.Active and trigger.Selectable)
  if win._searchMode=="fallback-icon" then assert(width==320 and search.Size.X.Offset==32) end
  assert(math.abs(right-(profileLeft-8))<1e-8,"search must be adjacent to profile")
  assert(titleRight<=left-8+1e-8 and subtitleRight<=left-8+1e-8,"title allocation overlaps search")
  assert(leftDrag<=left-8+1e-8,"drag overlaps search")
  local label=trigger:FindFirstChild("QuickSearchLabel");local hint=trigger:FindFirstChild("ShortcutHint")
  assert(label.Visible==(win._searchMode=="full" or win._searchMode=="label"))
  assert(hint.Visible==(win._searchMode=="full"))
 end
end
-- Extremely narrow window remains keyboard-searchable even though the
-- invisible zero-size trigger cannot be hit by a pointer.
root.AbsoluteSize=Vector2.new(240,380);root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(win._searchMode=="hidden")
local keyboard=game:GetService("UserInputService")
local oldIsKeyDown=keyboard.IsKeyDown
keyboard.IsKeyDown=function(_,key) return key==Enum.KeyCode.LeftControl end
keyboard.InputBegan:Fire({KeyCode=Enum.KeyCode.K},false);assert(win.Search:IsOpen(),"hidden trigger loses Ctrl+K")
local centeredCard=assert(win.Search._portalCard)
ui.overlay.AbsolutePosition=Vector2.new(40,20);ui.overlay.AbsoluteSize=Vector2.new(1000,800)
local function verifyWindowCenter()
 local screen=ui.overlay.AbsoluteSize;local origin=ui.overlay.AbsolutePosition
 local centerX=root.AbsolutePosition.X-origin.X+root.AbsoluteSize.X/2
 local centerY=root.AbsolutePosition.Y-origin.Y+root.AbsoluteSize.Y/2
 local w,h=centeredCard.Size.X.Offset,centeredCard.Size.Y.Offset
 local x=math.clamp(centerX-w/2,6,screen.X-w-6)
 local y=math.clamp(centerY-h/2,6,screen.Y-h-6)
 assert(math.abs(centeredCard.Position.X.Offset-x)<1e-8 and math.abs(centeredCard.Position.Y.Offset-y)<1e-8,"palette not window-centered/clamped")
end
ui.overlay:GetPropertyChangedSignal("AbsoluteSize"):Fire();verifyWindowCenter()
-- Reflow on moving/resizing the real window, including physically clamped edges.
for _,g in ipairs({{300,170,560,380},{170,120,780,550},{40,20,240,180},{48,28,984,784}}) do
 root.AbsolutePosition=Vector2.new(g[1],g[2]);root.AbsoluteSize=Vector2.new(g[3],g[4])
 root:GetPropertyChangedSignal("AbsolutePosition"):Fire();root:GetPropertyChangedSignal("AbsoluteSize"):Fire();verifyWindowCenter()
end
root.AbsolutePosition=Vector2.new(240,220);root.AbsoluteSize=Vector2.new(240,380)
root:GetPropertyChangedSignal("AbsolutePosition"):Fire();root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
keyboard.InputBegan:Fire({KeyCode=Enum.KeyCode.K},false);assert(not win.Search:IsOpen())
keyboard.IsKeyDown=oldIsKeyDown
print("V11 adjacent search trigger and window-centered palette PASS: widths 240–2400, label/icon/fallback/hidden, moved/resized/edge/maximized, gaps, drag and hidden Ctrl+K")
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
assert(not ui._hoverStates[first.Button] and not ui._hoverStates[second.Button],"sidebar must not register hover interaction")
local bg,fg=first.Button.BackgroundColor3,first.Button.TextColor3
first.Button.MouseEnter:Fire();iconTone(first,ui.tokens.Muted)
assert(first.Button.BackgroundColor3==bg and first.Button.TextColor3==fg and not first.Indicator.Visible)
first.Button.MouseLeave:Fire();iconTone(first,ui.tokens.Muted)
first.Button.SelectionGained:Fire();local outline=assert(first.Button:FindFirstChild("TabFocusOutline"))
assert(outline.Transparency==0 and first.Button.BackgroundColor3==bg and first.Button.TextColor3==fg)
first.Button.SelectionLost:Fire();assert(outline.Transparency==1)
-- Selected-only marker motion with fixture absolute geometry. The mock
-- applies tween goals immediately, so we test lifecycle, not timing.
temp.Sidebar.AbsolutePosition=Vector2.new(20,90)
temp.Sidebar.AbsoluteSize=Vector2.new(200,300)
first.Indicator.AbsolutePosition=Vector2.new(30,134)
second.Indicator.AbsolutePosition=Vector2.new(30,166)
ui:SetReducedMotion(false)
assert(temp:SelectTab(first))
local motion=assert(temp._tabIndicatorMotion)
local viewport=assert(temp._tabIndicatorViewport)
local ghost=assert(temp._tabIndicatorGhost)
assert(viewport.Visible and viewport.ClipsDescendants and not viewport.Active and not ghost.Active)
assert(not first.Indicator.Visible and not second.Indicator.Visible and ghost.Position.Y.Offset==44)
assert(temp:SelectTab(first) and temp._tabIndicatorMotion==motion,"same selected tab restarts motion")
assert(temp:SelectTab(second) and temp._tabIndicatorMotion~=motion and not motion.Scroll.Connected)
assert(ghost.Position.Y.Offset==76 and viewport.Visible and not second.Indicator.Visible)
temp.Sidebar:GetPropertyChangedSignal("CanvasPosition"):Fire()
assert(not temp._tabIndicatorMotion and not viewport.Visible and second.Indicator.Visible and not first.Indicator.Visible)
temp:SelectTab(first);assert(temp._tabIndicatorMotion)
temp:SetSidebarCollapsed(true);assert(not temp._tabIndicatorMotion and not viewport.Visible and not first.Indicator.Visible)
temp:SetSidebarCollapsed(false);assert(first.Indicator.Visible)
temp:SelectTab(second);assert(temp._tabIndicatorMotion)
temp.Root:GetPropertyChangedSignal("AbsoluteSize"):Fire();assert(not temp._tabIndicatorMotion and second.Indicator.Visible)
temp:SelectTab(first);assert(temp._tabIndicatorMotion)
temp:SetVisible(false);assert(not temp._tabIndicatorMotion and first.Indicator.Visible and not viewport.Visible)
temp:SetVisible(true);temp:SelectTab(second);assert(temp._tabIndicatorMotion)
ui:SetReducedMotion(true);assert(not temp._tabIndicatorMotion and second.Indicator.Visible and not viewport.Visible)
temp:SelectTab(first);assert(not temp._tabIndicatorMotion and first.Indicator.Visible)
print("V11 sidebar PASS: no hover, separate keyboard focus, selection-only tween, interruption, scroll/resize/hide/collapse/reduced-motion snap")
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

-- V10 custom native artwork, scoped runtime motion and close confirmation.
local custom=ui:CreateWindow({BrandImage=123,OnClose=function() end})
assert(custom.BrandImage.Image=="rbxassetid://123" and custom.BrandMark==nil)
assert(not custom:SetBrandImage("https://example.invalid/logo.png") and custom.BrandImage.Image=="rbxassetid://123")
assert(custom:SetBrandImage(nil) and custom.BrandImage==nil and custom.BrandMark.Visible)
assert(#custom.BrandMark:GetChildren()==2,"brand diamond loops")
assert(custom:SetBrandImage("rbxassetid://4321") and not custom.BrandMark.Visible)
local customTab=custom:AddTab({Title="Custom",IconName="home",IconImage="999"})
assert(customTab.IconImageObject.Image=="rbxassetid://999" and not customTab.IconObject.Visible)
custom:SetSidebarCollapsed(true)
assert(customTab.IconImageObject.Position.X.Scale==.5 and customTab.Button.Text=="")
custom:SetSidebarCollapsed(false)
assert(customTab.IconImageObject.Position.X.Offset==-22 and customTab.Button.Text=="Custom")
assert(not customTab:SetIconImage("http://not-roblox") and customTab.IconImageObject.Image=="rbxassetid://999")
assert(customTab:SetIconImage(nil) and customTab.IconImageObject==nil and customTab.IconObject.Visible)
custom:Destroy()
local observed={};local motionOwner=Instance.new("Frame");motionOwner.Parent=root
local unsubscribe=ui:ObserveReducedMotion(motionOwner,function(value) table.insert(observed,value) end)
ui:SetReducedMotion(false);ui:SetReducedMotion(false);assert(#observed==1 and observed[1]==false)
ui:SetReducedMotion(true);assert(#observed==2 and observed[2]==true)
motionOwner:Destroy();ui:SetReducedMotion(false);assert(#observed==2);unsubscribe();unsubscribe()
resetWindow();win:SetMinimized(true)
local firstGhost=assert(win._transition);assert(firstGhost.Name=="WindowTransition" and not firstGhost.Active and win.Minimized and not root.Visible)
assert(win._transitionDuration==.28 and firstGhost:FindFirstChildOfClass("UIStroke").Transparency==.12,"window transition not perceptible")
local customDuration=ui:CreateWindow({WindowTransitionDuration=.4});assert(customDuration._transitionDuration==.4);customDuration:Destroy()
local minDuration=ui:CreateWindow({WindowTransitionDuration=0});assert(minDuration._transitionDuration==.12);minDuration:Destroy()
win:SetMinimized(false);assert(win._transition and win._transition~=firstGhost and not firstGhost.Parent and root.Visible)
ui:SetReducedMotion(true);assert(not win._transition)
local closes=0
local confirm=ui:CreateWindow({OnClose=function() closes+=1 end})
confirm.Root.AbsolutePosition=Vector2.new(320,180);confirm.Root.AbsoluteSize=Vector2.new(540,420)
assert(confirm:RequestClose() and confirm.CloseDialog:IsOpen())
local closeCard=assert(confirm.CloseDialog._portalCard)
local function assertCloseCenter()
 local origin=ui.overlay.AbsolutePosition;local screen=ui.overlay.AbsoluteSize;local window=confirm.Root
 local w,h=closeCard.Size.X.Offset,closeCard.Size.Y.Offset
 assert(closeCard.Position.X.Offset==math.clamp(window.AbsolutePosition.X-origin.X+(window.AbsoluteSize.X-w)/2,6,screen.X-w-6))
 assert(closeCard.Position.Y.Offset==math.clamp(window.AbsolutePosition.Y-origin.Y+(window.AbsoluteSize.Y-h)/2,6,screen.Y-h-6))
end
assertCloseCenter()
confirm.Root.AbsolutePosition=Vector2.new(48,28);confirm.Root.AbsoluteSize=Vector2.new(984,784)
confirm.Root:GetPropertyChangedSignal("AbsolutePosition"):Fire();confirm.Root:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assertCloseCenter()
assert(not confirm:RequestClose());confirm:CancelClose();assert(closes==0 and confirm.Root.Visible and not confirm.CloseDialog:IsOpen())
assert(confirm:RequestClose());local closeModal=ui.overlay:FindFirstChild("PopupLayer");local accept
for _,item in ipairs(closeModal:GetDescendants()) do if item.ClassName=="TextButton" and item.Text=="Close window" then accept=item;break end end
assert(accept,"confirmation button missing");accept.Activated:Fire();accept.Activated:Fire();assert(closes==1 and not confirm.Root.Visible)
confirm:SetVisible(true);assert(confirm:RequestClose());confirm:SetMaximized(true);assert(not confirm.CloseDialog:IsOpen() and closes==1)
confirm:SetMaximized(false);confirm:Destroy()
local bypass=ui:CreateWindow({CloseConfirm=false,DestroyOnClose=true,OnClose=function() closes+=1 end});assert(bypass:RequestClose() and bypass.Root==nil and closes==2)

-- V12 true live-window slide lifecycle: fake a native Tween.Completed
-- signal but do not advance its clock. This tests pending/reversal states
-- separately from the adapter's immediate no-signal fallback.
local serviceBefore=game.GetService
function game:GetService(n)
 if n=="TweenService" then
  return {Create=function(_,obj,info,props)
   local complete={};function complete:Once(fn) self.Callback=fn end
   return {Completed=complete,Play=function() end,Cancel=function() end,Destroy=function() end}
  end}
 end
 return serviceBefore(self,n)
end
ui:SetReducedMotion(false)
local visual=ui:CreateWindow({WindowOpenDuration=.32,WindowCloseDuration=.22,Size=UDim2.fromOffset(500,360)})
local entering=assert(visual._visibilityMotion);local rest=entering.RestPosition
assert(entering.Direction=="opening" and entering.Duration==.32 and visual:IsVisible() and visual.Root.Visible)
assert(entering.StartPosition.Y.Offset==rest.Y.Offset+56 and entering.EndPosition==rest and visual.Root.Position==entering.StartPosition)
assert(visual.Root:GetAttribute("EtherealVisibilityLocked")==true and entering.Shield.Parent==visual.Root and entering.Shield.Active and not entering.Shield.Selectable)
local entrySize=visual.Root.Size
local content=visual:AddTab("Controls");local action=ui:Button(content.Content,{Text="Test"}).Root
action.Interactable=true;action.Selectable=true
visual.Root.Position=UDim2.new(rest.X.Scale,rest.X.Offset,rest.Y.Scale,rest.Y.Offset+21)
local interruptedPosition=visual.Root.Position
visual:SetVisible(false)
local leaving=assert(visual._visibilityMotion)
assert(leaving.Direction=="closing" and leaving.Duration==.22 and leaving.StartPosition==interruptedPosition and not visual:IsVisible() and visual.Root.Visible and not entering.Shield.Parent)
assert(not action.Interactable and not action.Selectable and not visual:RequestClose())
assert(visual.Root.Size==entrySize and visual:GetPosition()==rest)
visual:SetVisible(true);assert(visual:IsVisible() and visual._visibilityMotion.Direction=="opening" and action.Interactable and action.Selectable and not leaving.Shield.Parent)
visual:_settleVisibilityMotion();assert(visual.Root.Position==rest and visual.Root.Visible and not visual._visibilityMotion and visual.Root:GetAttribute("EtherealVisibilityLocked")==nil)
visual:SetVisible(false);assert(visual._visibilityMotion)
ui:SetReducedMotion(true);assert(not visual.Root.Visible and not visual._visibilityMotion and visual.Root.Position==rest and action.Interactable and action.Selectable)
visual:SetVisible(true);assert(visual.Root.Visible and visual:IsVisible() and not visual._visibilityMotion)
ui:SetReducedMotion(false);visual:SetVisible(false);visual.Root:GetPropertyChangedSignal("Size"):Fire()
assert(not visual.Root.Visible and not visual._visibilityMotion)
visual:SetVisible(true);local viewportMotion=assert(visual._visibilityMotion)
ui.canvas:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(not visual._visibilityMotion and not viewportMotion.Shield.Parent)
visual:Destroy()
local closeCount=0;local disposable=ui:CreateWindow({CloseConfirm=false,DestroyOnClose=true,OnClose=function() closeCount+=1 end})
assert(disposable:RequestClose() and closeCount==1 and disposable.Root and disposable._visibilityMotion.Direction=="closing")
assert(not disposable:RequestClose() and closeCount==1)
disposable:_settleVisibilityMotion();assert(not disposable.Root and closeCount==1)
local static=ui:CreateWindow({AnimateVisibility=false});assert(not static._visibilityMotion);static:SetVisible(false);assert(not static.Root.Visible and not static._visibilityMotion);static:Destroy()
game.GetService=serviceBefore
ui:SetReducedMotion(true)
print("V12 live-window slide PASS: actual position goals, stable size, input lock, reversal, reduced-motion/resize settle, callback once and delayed destroy")

-- V10 function search metadata must not build unvisited tab.
local searchWin=ui:CreateWindow();local aTab=searchWin:AddTab({Title="Home"})
local builds,activated=0,0;local deferredTarget
local bTab=searchWin:AddTab({Title="Tools",Build=function(tab)
 builds+=1;deferredTarget=ui:Button(tab.Content,{Text="Export"}).Root;deferredTarget.Name="ExportTarget"
end})
local searchEntry=searchWin:RegisterSearchItem("Tools",{Label="Export",Keywords={"report","download"},TargetName="ExportTarget",Focus=true,Action=function(tab,target) assert(tab==bTab and target==deferredTarget);activated+=1 end})
assert(searchEntry and builds==0 and rawget(bTab,"Content")==nil,"search eagerly built lazy tab")
assert(searchEntry:Activate())
-- Native scroll max excludes scrollbar/viewport chrome, not just the frame box.
local searchPage=bTab.Content;searchPage.AbsolutePosition=Vector2.new(0,0);searchPage.AbsoluteSize=Vector2.new(560,380);searchPage.AbsoluteWindowSize=Vector2.new(560,340);searchPage.AbsoluteCanvasSize=Vector2.new(560,1000)
deferredTarget.AbsolutePosition=Vector2.new(10,900);searchPage.CanvasPosition=Vector2.new(0,0)
drain();assert(searchWin.Selected==bTab and builds==1 and activated==1 and searchPage.CanvasPosition.Y==660,"uses native visible viewport extent for scroll clamp")
assert(searchEntry:Remove() and not searchEntry:Activate() and activated==1)
local external=ui:Button(aTab.Content,{Text="Outside"}).Root
local rejected=bTab:RegisterSearchItem({Label="Unsafe external target",ResolveTarget=function() return external end,Action=function(_,target) assert(target==nil);activated+=1 end})
assert(rejected:Activate() and activated==2);searchWin:Destroy()

-- Second touch cannot steal the launcher gesture; viewport/hide cancels it.
resetWindow();win:SetMinimized(true);local launcherStart=win.Launcher.Position
local launcherFinger=input(ty.Touch,40,60);local intruder=input(ty.Touch,80,90)
win.RestoreButton.InputBegan:Fire(launcherFinger);win.RestoreButton.InputBegan:Fire(intruder)
intruder.Position=Vector2.new(300,300);UIS.InputChanged:Fire(intruder);assert(win.Launcher.Position==launcherStart)
launcherFinger.Position=Vector2.new(100,120);UIS.InputChanged:Fire(launcherFinger);assert(win.Launcher.Position~=launcherStart)
ui.canvas.AbsoluteSize=Vector2.new(850,650);ui.canvas:GetPropertyChangedSignal("AbsoluteSize"):Fire()
local afterClamp=win.Launcher.Position;launcherFinger.Position=Vector2.new(300,400);UIS.InputChanged:Fire(launcherFinger);assert(win.Launcher.Position==afterClamp)
ui.canvas.AbsoluteSize=Vector2.new(1000,800);win:SetMinimized(false);resetWindow()
win.DragHandle.InputBegan:Fire(down);ui:SetVisible(false);local hiddenPosition=root.Position
UIS.InputChanged:Fire(input(ty.MouseMovement,500,500));assert(root.Position==hiddenPosition and root.Visible)
ui:SetVisible(true);assert(win:RequestClose());ui:SetVisible(false);assert(not win.CloseDialog:IsOpen() and root.Visible);ui:SetVisible(true)
print("V10 icon, runtime motion, close confirmation, lazy search and launcher lifecycle PASS")
-- Destroying an active gesture prevents subsequent movement on obsolete GUI.
win.DragHandle.InputBegan:Fire(down)
win:Destroy();drain()
local saved=root.Position
UIS.InputChanged:Fire(input(ty.MouseMovement,900,900));assert(root.Position==saved,"destroy disconnect")
ui:Destroy();drain();assert(#host:GetDescendants()==0)
print("Drag PASS: mouse delta/clamp/release, touch capture/focus release, resize delta/release, hover restore, slider quantize/release/focus loss/disabled, keyboard focus, touch scroll restoration, false options, tag width, destroy")
