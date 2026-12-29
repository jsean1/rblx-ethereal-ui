-- Controlled TweenService mock retains the real API's pending animation
-- state without claiming actual render timing. StudioQA samples real tweens.
local originalGet=game.GetService
local tweenLog={}
function game:GetService(name)
 if name=="TweenService" then
  return {Create=function(_,obj,info,props)
   local completed={};function completed:Once(fn) self.Callback=fn end
   local tween={Completed=completed,Play=function() end,Cancel=function() end,Destroy=function() end}
   tweenLog[#tweenLog+1]={Object=obj,Info=info,Props=props,Tween=tween}
   return tween
  end}
 end
 return originalGet(self,name)
end
local host=Instance.new("Folder")
local defaults={Open={Style="Slide",Duration=.37,EasingStyle="Expo"},Close={Style="Instant"}}
local ui=UI.new({Parent=host,ReducedMotion=false,MotionDefaults=defaults})
defaults.Open.Duration=.5
local allInstant={}
for _,action in ipairs({"Open","Close","Minimize","Restore","Maximize","Unmaximize"}) do allInstant[action]={Style="Instant"} end
local baseline=ui:CreateWindow({LoadAvatar=false,WindowOpenDuration=.4,Motion=allInstant})
local initial=baseline:GetMotionConfig();assert(initial.Open.Duration==.37 and initial.Open.EasingStyle=="Exponential")
initial.Open.Duration=999;assert(baseline:GetMotionConfig().Open.Duration==.37)
assert(not baseline:SetMotionConfig({Open={Duration=.7},Close={Style="Fade"}}))
assert(baseline:GetMotionConfig().Open.Duration==.37)
for _,bad in ipairs({{Open={Duration=0/0}},{Open={Distance=-1}},{Open={EasingStyle="Bounce"}},{Other={Style="Slide"}},{Open={Bad=true}}}) do assert(not baseline:SetMotionConfig(bad)) end
assert(baseline:SetMotionConfig({open={Style="sLiDe",Duration=2,EasingStyle="circ",EasingDirection="inout",Direction="right",Distance=200}}))
local config=baseline:GetMotionConfig().Open
assert(config.Style=="Slide" and config.Duration==1.2 and config.Distance==160 and config.EasingStyle=="Circular" and config.EasingDirection=="InOut")
assert(baseline:ResetMotionConfig() and baseline:GetMotionConfig().Open.Duration==.37 and baseline:GetMotionConfig().Close.Style=="Instant")
baseline:Destroy()
local existing=#ui.Root:GetDescendants()
assert(not pcall(function() ui:CreateWindow({Motion={Open={Style="NotAStyle"}}}) end) and #ui.Root:GetDescendants()==existing,"invalid config mounted window")
local function settle(w)
 if w._visibilityMotion then w:_settleVisibilityMotion() end
 w:_cancelTransition()
end
local function invoke(w,action)
 if action=="Open" then w:SetVisible(true)
 elseif action=="Close" then w:SetVisible(false)
 elseif action=="Minimize" then w:SetMinimized(true)
 elseif action=="Restore" then w:SetMinimized(false)
 elseif action=="Maximize" then w:SetMaximized(true)
 else w:SetMaximized(false) end
end
local function prepare(w,action)
 if action=="Open" then w:SetVisible(false)
 elseif action=="Restore" then w:SetMinimized(true)
 elseif action=="Unmaximize" then w:SetMaximized(true) end
end
local count=0
for _,action in ipairs({"Open","Close","Minimize","Restore","Maximize","Unmaximize"}) do
 for _,style in ipairs({"Slide","Outline","Instant"}) do
  local w=ui:CreateWindow({LoadAvatar=false,Size=UDim2.fromOffset(500,360),Motion=allInstant})
  w:AddTab("Fixture");prepare(w,action);settle(w)
  assert(w:SetMotionConfig({[action]={Style=style,Duration=.42,EasingStyle="Cubic",EasingDirection="InOut",Direction="Left",Distance=43}}))
  local n=#tweenLog;invoke(w,action)
  if style=="Instant" then assert(not w._visibilityMotion and not w._transition and not w._actionSlide)
  elseif action=="Open" or action=="Close" then
   local m=assert(w._visibilityMotion);assert(m.Style==style and m.Action==action and m.Duration==.42)
   if style=="Slide" then
    assert(w.Root.Visible and m.Shield.Parent)
    assert(action=="Open" and m.StartPosition.X.Offset==m.RestPosition.X.Offset+43 or action=="Close" and m.EndPosition.X.Offset==m.RestPosition.X.Offset-43)
   else
    assert(w._transition and w._transitionAction==action)
    assert(w.Root.Visible==(action=="Open"))
   end
  elseif style=="Outline" then assert(w._transition and w._transitionAction==action and not w._actionSlide)
  else
   local slide=assert(w._actionSlide);assert(slide.Action==action and slide.Duration==.42 and slide.Target.Size==slide.RestSize)
   assert(slide.StartPosition.X.Offset==slide.RestPosition.X.Offset+43 and slide.Shield.Parent)
   assert(slide.Target==(action=="Minimize" and w.Launcher or w.Root))
  end
  if style~="Instant" then
   assert(#tweenLog>n and tweenLog[n+1].Info[1]==.42 and tweenLog[n+1].Info[2]==Enum.EasingStyle.Cubic and tweenLog[n+1].Info[3]==Enum.EasingDirection.InOut,"native tween configuration not used")
  end
  settle(w)
  assert(not w._visibilityMotion and not w._transition and not w._actionSlide)
  assert(not w.Root:FindFirstChild("WindowVisibilityShield") and not w.Root:FindFirstChild("WindowActionSlideShield"))
  if w.Launcher then assert(not w.Launcher:FindFirstChild("WindowActionSlideShield") and w.RestoreButton.Active) end
  if action=="Open" or action=="Restore" then assert(w.Root.Visible) elseif action=="Close" or action=="Minimize" then assert(not w.Root.Visible) end
  w:Destroy();count+=1
 end
end
assert(count==18)
-- Rapid close during an actual maximize slide restores logical final rest,
-- not its intermediate painted position. Resize notification for already
-- committed final Size must not cancel the action's position tween.
local w=ui:CreateWindow({LoadAvatar=false,Motion=allInstant})
assert(w:SetMotionConfig({Maximize={Style="Slide"},Close={Style="Slide"},Open={Style="Slide"}}))
w:SetMaximized(true);local slide=assert(w._actionSlide);local rest=slide.RestPosition
w.Root:GetPropertyChangedSignal("Size"):Fire();assert(w._actionSlide==slide)
w:SetVisible(false);local close=assert(w._visibilityMotion);assert(close.RestPosition==rest)
w:SetVisible(true);assert(w._visibilityMotion and w._visibilityMotion.RestPosition==rest)
assert(w:SetMotionConfig({Minimize={Duration=.55}}) and w._visibilityMotion)
assert(w:SetMotionConfig({Open={Duration=.55}}) and not w._visibilityMotion and w.Root.Position==rest)
w:SetVisible(false);assert(w._visibilityMotion);ui:SetReducedMotion(true);assert(not w.Root.Visible and not w._visibilityMotion)
w:SetVisible(true);assert(w.Root.Visible and not w._visibilityMotion)
w:Destroy();ui:Destroy();drain()
print("V15 motion config PASS: 18 action/style combinations, canonical native easing, config merge/validation/copy/reset, geometry, interruption, no retained shields and reduced motion")
