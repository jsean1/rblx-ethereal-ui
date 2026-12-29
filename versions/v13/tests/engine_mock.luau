-- A structural mock only. No layout, actual inputs, instance validation, networking or GPU.
local UDim={new=function(s,o)return {Scale=s or 0,Offset=o or 0} end}
local UDim2={}
local udmt={__sub=function(x,y)return UDim2.new(x.X.Scale-y.X.Scale,x.X.Offset-y.X.Offset,x.Y.Scale-y.Y.Scale,x.Y.Offset-y.Y.Offset)end};function UDim2.new(a,b,c,d) return setmetatable({X=UDim.new(a,b),Y=UDim.new(c,d)},udmt) end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
function UDim2.fromScale(x,y) return UDim2.new(x,0,y,0) end
local Vector2={new=function(x,y)return {X=x or 0,Y=y or 0} end}
local Color3={}
function Color3.new(r,g,b)return {R=r or 0,G=g or 0,B=b or 0,ToHex=function(self)return string.format("%02X%02X%02X",self.R*255,self.G*255,self.B*255) end} end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
function Color3.fromHex(s) s=s:gsub("#","");return Color3.fromRGB(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5,6),16)) end
local Enum=setmetatable({}, {__index=function(t,k)local v=setmetatable({}, {__index=function(x,y)rawset(x,y,y);return y end});rawset(t,k,v);return v end})
local DateTime={now=function()return {ToLocalTime=function()return {Year=2026,Month=12,Day=29} end} end}
local TweenInfo={new=function(...)return {...} end}
local deferred={}
local task={defer=function(f)table.insert(deferred,f) end,delay=function(t,f) end}
local function drain() while #deferred>0 do local q=deferred;deferred={};for _,f in q do f() end end end
local function signal()
 local subs={}; return {Connect=function(_,f)local c={Connected=true};function c:Disconnect()self.Connected=false end;subs[c]=f;return c end,
 Fire=function(_,...)local snapshot=table.clone(subs);for c,f in snapshot do if c.Connected then f(...) end end end}
end
local methods={}
function methods:SetAttribute(k,v) self._attrs[k]=v end
function methods:GetAttribute(k) return self._attrs[k] end
function methods:GetChildren()return table.clone(self._kids) end
function methods:GetDescendants() local r={};local function rec(x)for _,y in x._kids do table.insert(r,y);rec(y) end end;rec(self);return r end
function methods:FindFirstChildOfClass(n)for _,x in self._kids do if x.ClassName==n then return x end end end
function methods:FindFirstChild(n,recursive) for _,x in self._kids do if x.Name==n then return x end end;if recursive then for _,x in self._kids do local f=x:FindFirstChild(n,true);if f then return f end end end end
function methods:IsDescendantOf(parent) local p=self.Parent;while p do if p==parent then return true end;p=p.Parent end;return false end
function methods:GetPropertyChangedSignal(k) local s=self._signals[k] or signal();self._signals[k]=s;return s end
function methods:ClearAllChildren()for _,x in self:GetChildren() do x:Destroy() end end
function methods:Destroy()if self._dead then return end;self._dead=true;self.Destroying:Fire();self:ClearAllChildren();self.Parent=nil end
function methods:IsA(k)return k==self.ClassName or k=="GuiObject" end
local eventNames={}
for _,n in string.split("Destroying Activated MouseEnter MouseLeave InputChanged InputBegan InputEnded FocusLost Focused Changed MouseButton1Down MouseButton1Up MouseButton2Click AncestryChanged ChildAdded ChildRemoved SelectionGained SelectionLost AbsoluteContentSizeChanged", " ")do eventNames[n]=true end
local mt={}
function mt.__index(t,k)
 if k=="Parent" then return rawget(t,"_parent") end
 if eventNames[k] then local v=signal();rawset(t,k,v);return v end
 if methods[k] then return methods[k] end
 local children=rawget(t,"_kids");if children then for _,child in ipairs(children) do if child.Name==k then return child end end end
 return nil
end
function mt.__newindex(t,k,v)
 if k~="Parent" then rawset(t,k,v);return end
 local p=rawget(t,"_parent");if p then local i=table.find(p._kids,t);if i then table.remove(p._kids,i) end end
 rawset(t,"_parent",v);if v then table.insert(v._kids,t) end
end
local Instance={new=function(c)return setmetatable({_kids={},_signals={},_attrs={},ZIndex=1,ClassName=c,Name=c,AbsolutePosition=Vector2.new(),AbsoluteSize=Vector2.new(560,380),CanvasPosition=Vector2.new(),Visible=true,Text="",Size=UDim2.new(),BackgroundTransparency=0},mt) end}
local game={GetService=function(self,n)return {InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),Create=function(_,obj,info,props)return {Play=function()for k,v in pairs(props or {}) do obj[k]=v end end,Cancel=function()end,Destroy=function()end}end,GenerateGUID=function()return "fixture" end} end}
local function typeof(v) if type(v)=="table" and v.ClassName then return "Instance" elseif type(v)=="table" and v.R then return "Color3" end;return type(v) end
local function warn(s)error(s,2) end
