-- Native charts. All coordinates below are pixels in the current plot rectangle.
local M = {}
local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
local colors = {"Chart1","Chart2","Chart3","Chart4","Chart5","Secondary"}
local function num(v,d)
	return type(v)=="number" and v==v and abs(v)<math.huge and v or d
end
-- Uniform-spacing monotone cubic interpolation, with harmonic tangents.
-- Opposing secants imply an extremum and therefore zero tangent.
local function tangent(a,b)
	if a*b<=0 then return 0 end
	return 2*a*b/(a+b)
end
local function curve(y0,y1,y2,y3,t)
	local d=y2-y1
	local m1=tangent(y1-y0,d)
	local m2=tangent(d,y3-y2)
	local t2,t3=t*t,t*t*t
	local y=(2*t3-3*t2+1)*y1+(t3-2*t2+t)*m1+(-2*t3+3*t2)*y2+(t3-t2)*m2
	return math.clamp(y,math.min(y1,y2),math.max(y1,y2))
end

local function make(kind,ctx,parent,o)
	o=o or {}
	local root=ctx:frame(parent,{Name=kind,Size=UDim2.new(1,0,0,math.clamp(num(o.Height or o.height,270),100,600)),ClipsDescendants=true},"Surface")
	ctx:radius(root,12)
	ctx:stroke(root,"Border")
	local heading=ctx:text(root,tostring(o.Title or o.title or kind),{Name="ChartTitle",Position=UDim2.fromOffset(16,12),Size=UDim2.new(1,-32,0,20),TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},"Text")
	if ctx.font then ctx:font(heading,"SemiBold") end
	local subtitle,metric,trend,trendText
	if o.Subtitle then subtitle=ctx:text(root,tostring(o.Subtitle),{Name="ChartSubtitle",Position=UDim2.fromOffset(16,34),Size=UDim2.new(1,-32,0,18),TextSize=12,TextTruncate=Enum.TextTruncate.AtEnd},"Muted") end
	if o.Metric then
		metric=ctx:text(root,tostring(o.Metric),{Name="ChartMetric",Position=UDim2.fromOffset(16,52),Size=UDim2.fromOffset(142,32),TextSize=24,TextXAlignment=Enum.TextXAlignment.Left},"Text");if ctx.font then ctx:font(metric,"SemiBold") end
		if o.Trend then
			local tone=tostring(o.Trend):sub(1,1)=="-" and "Danger" or "Success"
			trend=ctx:frame(root,{Name="ChartTrend",Position=UDim2.fromOffset(161,57),Size=UDim2.fromOffset(70,20),BackgroundTransparency=.9},tone);ctx:radius(trend,10)
			trendText=ctx:text(trend,tostring(o.Trend),{Name="ChartTrendText",Size=UDim2.fromScale(1,1),TextSize=11,TextXAlignment=Enum.TextXAlignment.Center},tone);if ctx.font then ctx:font(trendText,Enum.Font.GothamMedium) end
		end
	end
	local headerHeight=o.Metric and 94 or o.Subtitle and 61 or 46
	local hairline=ctx:frame(root,{Name="ChartHeaderRule",Position=UDim2.new(0,16,0,headerHeight-5),Size=UDim2.new(1,-32,0,1),BackgroundTransparency=.35,Visible=metric~=nil},"Border")
	local plot=ctx:frame(root,{Name="Plot",Position=UDim2.fromOffset(12,headerHeight),Size=UDim2.new(1,-24,1,-headerHeight-26),BackgroundTransparency=1,ClipsDescendants=true},"Surface")
	local tip=ctx:text(root,"",{Name="ChartReadout",Position=UDim2.new(0,16,1,-23),Size=UDim2.new(1,-32,0,18),TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},"Muted")
	local h={Root=root}
	local data=o.Data or o.data or {}
	if kind=="GaugeChart" and type(data)=="table" and #data==0 then data={o.Value or o.value or 0} end
	local layer, hits, pending, dead=nil,{},false,false
 local revision,lastRevision,lastW,lastH,lastBackground=0,-1,nil,nil,nil
	local cursor,marker,queue,center,hoverTip
	local smoothChart=kind=="AreaChart" or kind=="LineChart"
	local continuous=smoothChart and o.HoverMode~="Nearest"
	local tracks,hoverSeries={},{}
	local hoverState={Active=false};local plotLeft,plotRight,plotTop,plotBottom=0,0,0,0
	local keyConnection,keyIndex;local tooltipW,tooltipH
	local function hideHover()
		hoverState.Active=false
		if cursor and cursor.Parent then cursor.Visible=false end
		if marker and marker.Parent then marker.Visible=false end
		if hoverTip and hoverTip.Parent then hoverTip.Visible=false end
		if tip.Parent and tip.Text~="No data" then tip.Text="" end
	end
	local function stopKeys() if keyConnection then keyConnection:Disconnect();keyConnection=nil end;keyIndex=nil end
	local timeframeCount=0
	local buttons,buttonOrder={},{};local currentTimeframe=o.DefaultTimeframe;local timeGroup
	local timeframes=o.Timeframes or o.timeframes
	if type(timeframes)=="table" then
		local keys={}
		for k in pairs(timeframes) do if type(k)=="string" and type(timeframes[k])=="table" then table.insert(keys,k) end end
		table.sort(keys,function(a,b) local x,y=tonumber(a:match("%d+")) or 0,tonumber(b:match("%d+")) or 0;if x==y then return a<b end;return x<y end)
		timeframeCount=math.min(4,#keys)
		if not currentTimeframe or not timeframes[currentTimeframe] then currentTimeframe=keys[1] end
		if currentTimeframe then data=timeframes[currentTimeframe] end
		local defaultIndex;for i,key in ipairs(keys) do if key==currentTimeframe then defaultIndex=i;break end end;if defaultIndex and defaultIndex>timeframeCount then keys[timeframeCount]=currentTimeframe end
		if timeframeCount>0 then
			timeGroup=ctx:frame(root,{Name="TimeframeGroup",Size=UDim2.fromOffset(timeframeCount*43+6,28)},"Background");ctx:radius(timeGroup,8);ctx:stroke(timeGroup,"Border")
		end
		for i=1,timeframeCount do
			local key=keys[i]
			local button=ctx:button(timeGroup,key,{Name="ChartTimeframe",Size=UDim2.fromOffset(41,22),Position=UDim2.fromOffset(3+(i-1)*43,3),TextSize=11,BackgroundTransparency=key==currentTimeframe and 0 or 1},key==currentTimeframe and "Secondary" or "Background")
			ctx:radius(button,5);buttons[key]=button;buttonOrder[i]=button;ctx:bind(button,"TextColor3",key==currentTimeframe and "Text" or "Muted")
			ctx:connect(root,button.Activated,function() h:SetTimeframe(key) end)
		end
	end
	local function layoutHeader()
		local w,ht=root.AbsoluteSize.X,root.AbsoluteSize.Y
		local groupW=math.min(timeframeCount*43+6,math.max(30,w-32))
		local compact=timeGroup~=nil and w>0 and w<groupW+168 and ht>=145
		local extra=compact and 31 or 0
		local reserve=timeGroup and not compact and groupW+8 or 0
		heading.Size=UDim2.fromOffset(math.max(1,w-32-reserve),20)
		if timeGroup then
			timeGroup.Size=UDim2.fromOffset(groupW,28);timeGroup.Position=compact and UDim2.fromOffset(16,35) or UDim2.new(1,-16-groupW,0,10)
			local step=math.max(1,(groupW-6)/timeframeCount)
			for i,button in ipairs(buttonOrder) do
				local x=3+math.floor((i-1)*step+.5);local nextX=3+math.floor(i*step+.5)
				button.Position=UDim2.fromOffset(x,3);button.Size=UDim2.fromOffset(math.max(1,nextX-x-2),22)
			end
		end
		if subtitle then subtitle.Position=UDim2.fromOffset(16,34+extra) end
		local metricY=(subtitle and 54 or 36)+extra
		if metric then
			metric.Position=UDim2.fromOffset(16,metricY)
			local metricW=math.max(48,math.min(142,w-32-(trend and 78 or 0)));metric.Size=UDim2.fromOffset(metricW,32)
			if trend then trend.Position=UDim2.fromOffset(16+metricW+4,metricY+6) end
		end
		local target=(metric and (metricY+40) or (subtitle and 61+extra or 46+extra))
		-- Preserve at least a small plot when the caller deliberately requests a tiny chart.
		headerHeight=math.min(target,math.max(40,ht-55))
		if metric then metric.Visible=headerHeight>=metricY+32;if trend then trend.Visible=metric.Visible and w>=150 end end
		if subtitle then subtitle.Visible=headerHeight>=34+extra+18 end
		hairline.Visible=metric~=nil and metric.Visible;hairline.Position=UDim2.new(0,16,0,headerHeight-5)
		plot.Position=UDim2.fromOffset(12,headerHeight);plot.Size=UDim2.new(1,-24,1,-headerHeight-26)
	end
	layoutHeader()
	-- Inactive mounted tabs do not spend hundreds of GUI allocations while
	-- another tab's window is being resized. A visibility signal catches up once.
	local function visible()
		local node=root
		while node do
			if node.IsA and ((node:IsA("GuiObject") and node.Visible==false) or (node:IsA("ScreenGui") and node.Enabled==false)) then return false end
			node=node.Parent
		end
		return true
	end
	local function draw()
		if dead or not visible() then return end
		local w,ht=plot.AbsoluteSize.X,plot.AbsoluteSize.Y
		if w<2 or ht<2 then return end
		local background=kind=="AreaChart" and root.BackgroundColor3 or nil
		if w==lastW and ht==lastH and revision==lastRevision and background==lastBackground then return end
		lastW,lastH,lastRevision,lastBackground=w,ht,revision,background
		hideHover();if layer then layer:Destroy() end
		center=nil;tracks={};hoverSeries={}
		layer=ctx:frame(plot,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1},"Surface")
		hits={}
		local rows={}
		local src=type(data)=="table" and data or {data}
		local series=src.Series or src.series or o.Series
		if kind=="DepthChart" and (src.Bids or src.Asks) then
			series={{Name="Bid",Data=src.Bids or {},Color="Success"},{Name="Ask",Data=src.Asks or {},Color="Danger"}}
		end
		local limit=kind=="HeatmapChart" and 128 or 48
		local function push(item,i)
			local t=type(item)=="table" and item or {}
			local v=num(t.value or t.Value or t.y or t.close or t.Close or item,0)
			local label=tostring(t.label or t.Label or t.name or t.Name or t.date or i)
			local c=t.color or t.Color or colors[1+(i-1)%#colors]
			table.insert(rows,{v=v,label=label,c=c,t=t})
		end
		if kind=="HeatmapChart" and type(src[1])=="table" and src[1][1]~=nil then
			for y,row in ipairs(src) do
				if #rows>=limit then break end
				if type(row)=="table" then for x,v in ipairs(row) do
					if #rows>=limit then break end
					push({label=y..", "..x,value=v,x=x,yIndex=y},#rows+1)
				end end
			end
		else
			for i=1,math.min(#src,limit) do push(src[i],i) end
		end
		local n=#rows
		tip.Text=n==0 and not series and "No data" or ""
		if n==0 and not series then return end
		local function rect(x,y,a,b,col,rot,alpha,z)
			local custom=typeof(col)=="Color3"
			local token=type(col)=="string" and ctx.tokens[col] and col or "Primary"
			local props={BorderSizePixel=0,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(math.max(1,a),math.max(1,b)),Rotation=rot or 0,BackgroundTransparency=alpha or 0,ZIndex=z or 1}
			if custom then props.BackgroundColor3=col;return ctx:create("Frame",layer,props) end
			return ctx:frame(layer,props,token)
		end
		local function line(x,y,X,Y,col,thick)
			local dx,dy=X-x,Y-y
			local len=math.sqrt(dx*dx+dy*dy)
			rect((x+X-len)/2,(y+Y-thick)/2,len,thick,col,math.deg(math.atan2(dy,dx)))
		end
		local function hit(x,y,r,extra,a,b)
			table.insert(hits,{x=x,y=y,a=a,b=b,s=r.label..": "..(extra or tostring(r.v)),r=r})
		end
		local lo,hi=0,0
		for _,r in ipairs(rows) do lo=math.min(lo,r.v,num(r.t.low or r.t.Low,r.v)); hi=math.max(hi,r.v,num(r.t.high or r.t.High,r.v)) end
		if kind=="CandlestickChart" and n>0 then
			lo=math.huge;hi=-math.huge
			for _,r in ipairs(rows) do
				local t=r.t
				lo=math.min(lo,r.v,num(t.low or t.Low,r.v),num(t.open or t.Open,r.v))
				hi=math.max(hi,r.v,num(t.high or t.High,r.v),num(t.open or t.Open,r.v))
			end
			local span=math.max(1,hi-lo)*.05
			lo=lo-span;hi=hi+span
		end
		if hi==lo then hi=lo+1 end
		local left,right,top,bottom=0,w,3,ht-3
		local cartesian=kind=="AreaChart" or kind=="LineChart" or kind=="BarChart" or kind=="DepthChart" or kind=="CandlestickChart"
		if cartesian then left,right,top,bottom=math.min(48,w*.19),w-12,(series and 23 or 12),ht-23 end
		if bottom<top then bottom=top+1 end
		if right<left then right=left+1 end
		local pw=right-left
		plotLeft,plotRight,plotTop,plotBottom=left,right,top,bottom
		local function seriesX(i,count)
			if smoothChart then return count<=1 and left+pw/2 or left+(i-1)*pw/(count-1) end
			return left+(i-.5)*pw/math.max(1,count)
		end
		local function registerTrack(points,name,index)
			if #points==0 then return end
			tracks[#tracks+1]={Points=points,Name=tostring(name or "Value"),SeriesIndex=index}
			hoverSeries[#hoverSeries+1]={Name=tostring(name or "Value"),SeriesIndex=index}
		end
		local tickCount=4
		local function niceScale()
			local target=math.max(1e-12,hi-lo)/4
			local power=10^math.floor(math.log10(target))
			local ratio=target/power
			local step=power*(ratio<=1 and 1 or ratio<=2 and 2 or ratio<=2.5 and 2.5 or ratio<=5 and 5 or 10)
			lo=math.floor(lo/step)*step;hi=math.ceil(hi/step)*step
			if hi<=lo then hi=lo+step end
			tickCount=math.clamp(math.floor((hi-lo)/step+.5),1,6)
		end
		local function yy(v) return top+(bottom-top)*(1-(v-lo)/(hi-lo)) end
		local function label(value,x,y,width,height,align)
			local obj=ctx:text(layer,tostring(value),{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(width,height),TextSize=10,ZIndex=2,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=align or Enum.TextXAlignment.Center},"Muted")
			obj.BackgroundTransparency=1
			return obj
		end
		local function axisValue(v)
			if type(o.AxisFormatter)=="function" then local ok,result=pcall(o.AxisFormatter,v);if ok and result~=nil then return tostring(result) end end
			local mag=abs(v);local unit,div="",1
			if mag>=1e12 then unit,div="T",1e12 elseif mag>=1e9 then unit,div="B",1e9 elseif mag>=1e6 then unit,div="M",1e6 elseif mag>=1e3 then unit,div="k",1e3 end
			if div>1 then return (string.format("%.2f",v/div):gsub("0+$",""):gsub("%.$",""))..unit end
			return string.format("%.3g",v)
		end
		local function grid(records)
			for i=0,tickCount do
				local y=top+(bottom-top)*i/tickCount
				rect(left,y,pw,1,"Border",0,.42,2)
				local tick=label(axisValue(hi-(hi-lo)*i/tickCount),0,y-7,math.max(1,left-6),14,Enum.TextXAlignment.Right);tick.Name="YAxisLabel"
			end
			local count=#records
			local ticks=math.min(10,count,math.max(1,math.floor(pw/76)))
			for j=1,ticks do
				local i=math.floor(1+(count-1)*(j-1)/math.max(1,ticks-1)+.5)
				local xx=seriesX(i,count)
				local t=records[i].t
				local value=t.label or t.Label or t.date or i
				local tw=math.min(76,pw/math.max(1,ticks));local tick=label(value,math.clamp(xx-tw/2,0,math.max(0,w-tw)),bottom+6,tw,14);tick.Name="XAxisLabel"
			end
		end
		-- Each interval is subdivided into 2–10 monotone microsegments. Limit
		-- total to 160 per series (and overall 640) even for very large plots.
		local function smooth(points,c,fill,dash)
			if #points==1 then ctx:radius(rect(points[1].x-3,points[1].y-3,6,6,c,0,0,3),3);return end
			if #points<2 then return end
			local segments=math.clamp(math.floor(160/(#points-1)),2,10)
			for i=1,#points-1 do
				local a,b=points[i],points[i+1]
				local py=points[math.max(1,i-1)].y
				local ny=points[math.min(#points,i+2)].y
				local per=math.min(segments,math.max(2,math.ceil(abs(b.x-a.x)/4)))
				local prevX,prevY=a.x,a.y
				for j=1,per do
					local f=j/per
					local x=a.x+(b.x-a.x)*f
					local y=curve(py,a.y,b.y,ny,f)
					if fill then
						local z=yy(0)
						local my=(prevY+y)*.5
						-- Adjacent opaque, pre-blended gradient strips avoid the dark/bright seams
						-- of overlapping alpha-composited frames. Use a common horizontal pixel
						-- partition; both the fill and its baseline have identical backing colors.
						local sx,ex=math.floor(prevX+.5),math.floor(x+.5)
						if ex>sx then
							local surface=ctx.tokens.Surface
							local seriesColor=typeof(c)=="Color3" and c or ctx.tokens[c] or ctx.tokens.Chart1
							if typeof(surface)=="Color3" and typeof(seriesColor)=="Color3" and ColorSequence then
								local strength=.12+.15*math.clamp(abs(z-my)/math.max(1,bottom-top),0,1)
								local from=surface:Lerp(seriesColor,strength)
								-- UIGradient multiplies the background. Choose the component-wise
								-- maximum of both colors as its base so both endpoints are representable.
								local base=Color3.new(math.max(from.R,surface.R),math.max(from.G,surface.G),math.max(from.B,surface.B))
								local function factor(value)
									return Color3.new(base.R>0 and value.R/base.R or 0,base.G>0 and value.G/base.G or 0,base.B>0 and value.B/base.B or 0)
								end
								local col=rect(sx,math.min(z,my),ex-sx+.2,abs(z-my),base,0,0,1)
								ctx:create("UIGradient",col,{Rotation=my<z and 90 or -90,Color=ColorSequence.new(factor(from),factor(surface))})
							else
								local col=rect(sx,math.min(z,my),ex-sx,abs(z-my),c,0,.76,1)
								if NumberSequence then ctx:create("UIGradient",col,{Rotation=my<z and 90 or -90,Transparency=NumberSequence.new(0,1)}) end
							end
						end
					end
					if not dash or j%4<=1 then
						local dx,dy=x-prevX,y-prevY;local len=math.sqrt(dx*dx+dy*dy)
						if len>.001 then
							-- Half-pixel overlap eliminates joins without a UICorner per segment.
							rect((prevX+x-len-1)/2,(prevY+y-2.5)/2,len+1,2.5,c,math.deg(math.atan2(dy,dx)),0,3)
						end
					end
					prevX,prevY=x,y
				end
			end
		end
		local cx,cy,rr=w/2,ht/2,math.min(w,ht)*0.43
		if kind=="RadialChart" then
			local rings=math.min(n,5)
			for i=1,rings do
				local r=rows[i]
				local radius=rr*(1-(i-1)*.155)
				local thickness=math.max(2,rr*.105)
				local percent=math.clamp(r.v/math.max(1e-9,num(o.Max,100)),0,1)
				for j=1,72 do
					local a=-pi/2+(j-.5)*2*pi/72
					local x,y=cx+radius*cos(a),cy+radius*sin(a)
					local arc=(radius+thickness/2)*2*pi/72+1
					rect(x-arc/2,y-thickness/2,arc,thickness,j/72<=percent and r.c or "Border",math.deg(a)+90)
					hit(x,y,r,string.format("%g (%.0f%%)",r.v,percent*100))
				end
			end
			local txt=ctx:text(layer,string.format("%.0f%%",math.clamp(rows[1].v/math.max(1e-9,num(o.Max,100)),0,1)*100),{Position=UDim2.fromOffset(cx-25,cy-10),Size=UDim2.fromOffset(50,20),TextSize=16},"Text")
		elseif kind=="GaugeChart" then
			-- Allocate the baseline and value inside the plot. No rotated arc or tick
			-- is allowed to consume the footer or extend outside the plot bounds.
			if w<48 or ht<36 then tip.Text="Expand chart to view gauge";return end
			local min,max=num(o.Min or o.min,0),num(o.Max or o.max,100)
			if max<=min then max=min+1 end
			local value=rows[1].v
			local fraction=math.clamp((value-min)/(max-min),0,1)
			local detailed=w>=180 and ht>=100
			local gutter=detailed and 24 or 10
			local footer=detailed and 36 or 20
			local outer=math.min(w/2-gutter,ht-footer-gutter-2)
			if outer<5 then tip.Text="Expand chart to view gauge";return end
			local cy=math.floor((ht-footer+outer+gutter)/2)
			local thickness=math.clamp(outer*.16,2,14)
			local rr=outer-thickness/2-2
			local steps=math.clamp(math.ceil(rr*math.pi/3),24,80)
			local thresholds=o.Thresholds or {.6,.8}
			local low=math.clamp(num(thresholds[1],.6),0,1)
			local high=math.clamp(num(thresholds[2],.8),low,1)
			for j=1,steps do
				local f=(j-.5)/steps
				local a=pi+pi*f
				local x,y=cx+rr*cos(a),cy+rr*sin(a)
				local color=f<low and "Success" or f<high and "Warning" or "Danger"
				local arc=(rr+thickness/2)*pi/steps+.75
				local segment=rect(x-arc/2,y-thickness/2,arc,thickness,color,math.deg(a)+90,if f<=fraction then .05 else .58,2)
				segment.Name="GaugeArc"
				hit(x,y,rows[1])
			end
			local count=detailed and 4 or 2
			for j=0,count do
				local f=j/count;local a=pi+pi*f
				local ux,uy=cos(a),sin(a)
				local tickR=outer+2
				local tickEnd=outer+(detailed and 5 or 3)
				local dx,dy=(tickEnd-tickR)*ux,(tickEnd-tickR)*uy
				local tick=rect(cx+(tickR+tickEnd)*ux/2-math.sqrt(dx*dx+dy*dy)/2,cy+(tickR+tickEnd)*uy/2-.5,math.sqrt(dx*dx+dy*dy),1,"Muted",math.deg(a),.25,2)
				tick.Name="GaugeTick"
				if detailed or j==0 or j==count then
					local tw=detailed and 38 or 22
					local tx=cx+(outer+10)*ux-tw/2
					local ty=cy+(outer+10)*uy-6
					local scale=label(string.format("%.3g",min+(max-min)*f),math.clamp(tx,0,w-tw),math.clamp(ty,0,ht-12),tw,12)
					scale.Name="GaugeScale"
				end
			end
			local a=pi+pi*fraction
			local ux,uy=cos(a),sin(a)
			local dx,dy=ux*rr*.76,uy*rr*.76
			local len=math.sqrt(dx*dx+dy*dy)
			local needle=rect(cx+dx/2-len/2,cy+dy/2-1,len,2,"Text",math.deg(a),0,3)
			needle.Name="GaugeNeedle"
			local arrow=math.min(7,rr*.18)
			for _,side in ipairs({-1,1}) do
				local x,y=cx+dx,cy+dy
				local ex,ey=x-arrow*ux+side*arrow*.55*(-uy),y-arrow*uy+side*arrow*.55*ux
				local ax,ay=ex-x,ey-y
				local length=math.sqrt(ax*ax+ay*ay)
				local head=rect((x+ex-length)/2,(y+ey-2)/2,length,2,"Text",math.deg(math.atan2(ay,ax)),0,3)
				head.Name="GaugeNeedle"
			end
			local pivot=rect(cx-4,cy-4,8,8,"Text",0,0,4);pivot.Name="GaugePivot";ctx:radius(pivot,4)
			local valueW=math.min(w-4,128)
			local valueH=detailed and 23 or 15
			local txt=ctx:text(layer,tostring(o.DisplayValue or rows[1].t.DisplayValue or string.format("%g",value))..tostring(o.Unit or ""),{Position=UDim2.fromOffset(cx-valueW/2,math.min(ht-valueH,cy+5)),Size=UDim2.fromOffset(valueW,valueH),TextSize=detailed and 19 or 12,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4},"Text")
			txt.Name="GaugeValue"
		elseif kind=="DonutChart" then
			local start=-pi/2
			local sweep=2*pi
			local thickness=math.max(3,rr*0.33)
			local sum=0
			for _,r in ipairs(rows) do sum=sum+math.max(0,r.v) end
			local idx,cum=1,math.max(0,rows[1].v)
			for j=1,96 do
				local f=(j-.5)/96
				while idx<n and sum*f>cum do idx=idx+1;cum=cum+math.max(0,rows[idx].v) end
				local r=rows[idx]
				local a=start+sweep*f
				local x,y=cx+rr*cos(a),cy+rr*sin(a)
				local color=r.c
				if sum==0 then color="Border" end
				local arc=(rr+thickness/2)*sweep/96+1
				rect(x-arc/2,y-thickness/2,arc,thickness,color,math.deg(a)+90)
				hit(x,y,r)
			end
				center=ctx:text(layer,string.format("%g",sum),{Position=UDim2.fromOffset(cx-40,cy-12),Size=UDim2.fromOffset(80,24),TextSize=16},"Text")
				if w>rr*2+130 then
					local lx=math.min(w-105,cx+rr+12)
					for i=1,math.min(n,math.floor(ht/17),6) do
						local r=rows[i]
						rect(lx,(i-1)*17+4,8,8,r.c)
						ctx:text(layer,r.label.." "..tostring(r.v),{Position=UDim2.fromOffset(lx+13,(i-1)*17),Size=UDim2.fromOffset(90,16),TextSize=10,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},"Muted")
					end
				end
		elseif kind=="RadarChart" and not series then
			local radar=true
			for ring=1,3 do
				for i=1,n do
					local a=-pi/2+2*pi*(i-1)/n;local b=a+2*pi/n
					line(cx+rr*ring/3*cos(a),cy+rr*ring/3*sin(a),cx+rr*ring/3*cos(b),cy+rr*ring/3*sin(b),"Border",1)
				end
			end
			local lastX,lastY,firstX,firstY
			for i,r in ipairs(rows) do
				local a=-pi/2+2*pi*(i-1)/n
				local ex,ey=cx+rr*cos(a),cy+rr*sin(a)
				line(cx,cy,ex,ey,"Border",1)
				local f=math.clamp((r.v-lo)/(hi-lo),0,1)
				local x,y=cx+rr*f*cos(a),cy+rr*f*sin(a)
				if radar then
					if lastX then line(lastX,lastY,x,y,"Primary",2) else firstX,firstY=x,y end
					lastX,lastY=x,y
				else line(cx,cy,x,y,r.c,math.max(2,math.min(10,rr/n))) end
				rect(x-2,y-2,4,4,radar and "Primary" or r.c);hit(x,y,r)
			end
			if radar and n>2 then line(lastX,lastY,firstX,firstY,"Primary",2) end
		elseif kind=="TreemapChart" then
			-- Ranked, weight-preserving binary partitions. The full leaf rectangle
			-- represents the value; a <=1px inset separates colors visually.
			local positive={}
			local total=0
			for i,r in ipairs(rows) do if r.v>0 then r.order=i;table.insert(positive,r);total=total+r.v end end
			table.sort(positive,function(a,b) if a.v==b.v then return a.order<b.order end return a.v>b.v end)
			local function compactValue(v)
				if v>=1e12 then return string.format("%.3gT",v/1e12) elseif v>=1e9 then return string.format("%.3gB",v/1e9) elseif v>=1e6 then return string.format("%.3gM",v/1e6) elseif v>=1e3 then return string.format("%.3gK",v/1e3) end
				return string.format("%.3g",v)
			end
			local function split(a,b,x,y,width,height,sum)
				if a==b then
					local r=positive[a]
					if width<1 or height<1 then return end
					local tile=ctx:frame(layer,{Name="TreemapTile",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(width,height),BackgroundTransparency=.77,ClipsDescendants=true},type(r.c)=="string" and ctx.tokens[r.c] and r.c or "Primary")
					if typeof(r.c)=="Color3" then tile.BackgroundColor3=r.c end
					ctx:stroke(tile,"Surface")
					-- Small blocks remain represented and inspectable but omit labels
					-- rather than overlap adjacent areas or distort their weights.
					local inset=width>=120 and 8 or 4
					local labelW=width-inset*2
					local display=tostring(r.t.DisplayValue or r.t.displayValue or (compactValue(r.v)..tostring(o.Unit or "")))
					if width>=46 and height>=inset+14 then
						local name=ctx:text(tile,r.label,{Name="TreemapLabel",Position=UDim2.fromOffset(inset,inset),Size=UDim2.fromOffset(labelW,14),TextSize=width>=140 and 12 or 10,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left},"Text")
						if ctx.font then ctx:font(name,Enum.Font.GothamMedium) end
					end
					if width>=48 and height>=inset+33 then
						local val=ctx:text(tile,display,{Name="TreemapValue",Position=UDim2.fromOffset(inset,inset+15),Size=UDim2.fromOffset(labelW,18),TextSize=width>=140 and 16 or 11,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left},"Text")
						if ctx.font then ctx:font(val,Enum.Font.GothamMedium) end
					end
					if width>=100 and height>=inset+48 then ctx:text(tile,string.format("%.1f%% of total",r.v/total*100),{Position=UDim2.fromOffset(inset,inset+34),Size=UDim2.fromOffset(labelW,14),TextSize=10,TextXAlignment=Enum.TextXAlignment.Left},"Muted") end
					hit(x+width/2,y+height/2,r,display..string.format(" (%.1f%%)",r.v/total*100),width/2,height/2)
					return
				end
				local k,part=a,positive[a].v
				while k<b-1 and abs(part+positive[k+1].v-sum/2)<abs(part-sum/2) do k=k+1;part+=positive[k].v end
				local other=sum-part
				if other<=0 then return end
				local f=part/sum
				if width>=height then split(a,k,x,y,width*f,height,part);split(k+1,b,x+width*f,y,width*(1-f),height,other)
				else split(a,k,x,y,width,height*f,part);split(k+1,b,x,y+height*f,width,height*(1-f),other) end
			end
			if #positive>0 then split(1,#positive,0,0,w,ht,total) end
		elseif kind=="HeatmapChart" then
			local cols=math.max(1,math.floor(num(o.Columns or o.columns,math.ceil(math.sqrt(n*w/ht)))))
			if rows[1].t.yIndex then cols=0;for _,r in ipairs(rows) do cols=math.max(cols,r.t.x) end end
			local nr=math.ceil(n/cols)
			for _,r in ipairs(rows) do nr=math.max(nr,r.t.yIndex or 1) end
			for i,r in ipairs(rows) do local cw,ch=w/cols,ht/nr
				local x=((r.t.yIndex and r.t.x-1) or ((i-1)%cols))*cw;local y=((r.t.yIndex and r.t.yIndex-1) or math.floor((i-1)/cols))*ch
				local cell=rect(x+1,y+1,cw-3,ch-3,"Chart1",0,.83*(1-(r.v-lo)/(hi-lo)));ctx:radius(cell,3)
				hit(x+cw/2,y+ch/2,r,nil,cw/2,ch/2)
			end
		elseif kind=="FunnelChart" then
			for i,r in ipairs(rows) do
				local band=ht/n
				local bw=w*math.clamp(r.v/math.max(hi,1e-9),0,1)
				local nextWidth=i<n and w*math.clamp(rows[i+1].v/math.max(hi,1e-9),0,1) or bw*.85
				for s=0,11 do local sw=bw+(nextWidth-bw)*s/12;rect((w-sw)/2,(i-1+s/12)*band,sw,math.max(1,band/12+.1),r.c) end
				if band>=20 and bw>=60 then label(r.label.."  "..string.format("%g",r.v),w*.2,(i-1)*band,w*.6,band) end
				hit(w/2,(i-.5)*band,r,nil,bw/2,band/2)
			end
		else
			local lx,ly=nil,nil
			if series then
				local list={}
				local count=math.min(4,#series)
				local maxn=0
				for j=1,count do
					local se=series[j]
					local vals=se.Data or se.data or {}
					local c=se.Color or se.color or colors[j]
					local label=se.Name or se.name or tostring(j)
					local sr={}
					for k=1,math.min(36,#vals) do
						local item=vals[k]
						local t=type(item)=="table" and item or {}
						local v=num(t.value or t.Value or t.y or item,0)
						lo=math.min(lo,v);hi=math.max(hi,v)
						table.insert(sr,{v=v,label=label.." / "..tostring(t.label or t.Label or k),c=c,t=t})
					end
					maxn=math.max(#sr,maxn);table.insert(list,sr)
				end
				if cartesian then
					niceScale()
					local longest=list[1] or {}
					for _,sr in ipairs(list) do if #sr>#longest then longest=sr end end
					grid(longest)
					local legendX=left+5
					for j,sr in ipairs(list) do
						local se=series[j]
						if sr[1] and legendX+60<right then
							local title=tostring(se.Name or se.name or j)
							local tw=math.min(130,math.max(46,#title*8+10),right-legendX-20)
							local dot=rect(legendX,4,8,8,sr[1].c);dot.Name="ChartLegendDot";ctx:radius(dot,4)
							local name=label(title,legendX+13,0,tw,16,Enum.TextXAlignment.Left);name.Name="ChartLegendLabel";name.TextSize=11
							legendX=legendX+tw+23
						end
					end
				end
				for j,sr in ipairs(list) do
					local points={}
					local lx,ly=nil,nil
					for i,r in ipairs(sr) do
						local step=pw/math.max(1,maxn)
						local x=seriesX(i,maxn)
						local y=yy(r.v);local zero=yy(0)
						if kind=="DepthChart" then
							x=j==1 and left+pw*.5*i/math.max(1,#sr) or left+pw*.5+pw*.5*(i-1)/math.max(1,#sr)
						end
						if kind=="RadarChart" then
							local a=-pi/2+2*pi*(i-1)/#sr
							local rad=rr*(r.v-lo)/(hi-lo)
							x=cx+rad*cos(a); y=cy+rad*sin(a)
						elseif kind=="BarChart" then
							local bw=step*.8/count
							x=x-step*.4+(j-.5)*bw
							ctx:radius(rect(x-bw*.43,math.min(y,zero),bw*.86,abs(zero-y),r.c),3)
						end
						table.insert(points,{x=x,y=y,r=r});
						if kind~="BarChart" and kind~="AreaChart" and kind~="LineChart" and lx then
							if kind=="DepthChart" then line(lx,ly,x,ly,r.c,2);line(x,ly,x,y,r.c,2) else line(lx,ly,x,y,r.c,2) end
						end
						if kind=="RadarChart" then ctx:radius(rect(x-2,y-2,4,4,r.c),2) end
						hit(x,y,r);lx,ly=x,y
					end
					if smoothChart then smooth(points,sr[1] and sr[1].c or "Chart1",kind=="AreaChart" and j==1,j>1 and kind=="AreaChart");registerTrack(points,series[j].Name or series[j].name or j,j) end
					if kind=="RadarChart" and #sr>2 then local rad=rr*(sr[1].v-lo)/(hi-lo);line(lx,ly,cx,cy-rad,sr[1].c,2) end
				end
			else
			niceScale();grid(rows)
			local zero=kind=="CandlestickChart" and bottom or yy(0);rect(left,math.clamp(zero,top,bottom),pw,1,"Border")
			local points={}
			local maxvol=0
			if kind=="CandlestickChart" then for _,r in ipairs(rows) do maxvol=math.max(maxvol,num(r.t.volume or r.t.Volume,0)) end end
			for i,r in ipairs(rows) do
				local step=pw/n;local x=seriesX(i,n);local y=yy(r.v);table.insert(points,{x=x,y=y,r=r})
				if kind=="BarChart" then ctx:radius(rect(x-step*.35,math.min(zero,y),step*.7,abs(zero-y),r.c),3)
				elseif kind=="CandlestickChart" then
					local t=r.t
					local op=num(t.open or t.Open,r.v);local cl=num(t.close or t.Close,r.v)
					local hh=yy(num(t.high or t.High,math.max(op,cl)));local ll=yy(num(t.low or t.Low,math.min(op,cl)))
					local cc=cl>=op and "Success" or "Danger"
					if maxvol>0 then local vh=math.max(0,num(t.volume or t.Volume,0))*ht*.2/maxvol;rect(x-step*.27,bottom-vh,step*.54,vh,cc,0,.75) end
					rect(x-.5,math.min(hh,ll),1,abs(hh-ll),cc);rect(x-step*.27,math.min(yy(op),yy(cl)),step*.54,abs(yy(op)-yy(cl)),cc)
					hit(x,y,r,string.format("O %g  H %g  L %g  C %g",op,num(t.high or t.High,math.max(op,cl)),num(t.low or t.Low,math.min(op,cl)),cl))
				else
					if kind=="DepthChart" and lx then line(lx,ly,x,ly,"Success",2);line(x,ly,x,y,"Success",2) end
				end
				if kind~="CandlestickChart" then hit(x,y,r) end
				lx,ly=x,y
			end
			if smoothChart then smooth(points,"Chart1",kind=="AreaChart",false);registerTrack(points,o.SeriesName or o.Title or "Value",1) end
			end
		end
		-- Keep pointer widgets outside the rebuilt geometry layer: zero
		-- creations on pointer movement and the same instances across redraws.
		if not cursor then
			cursor=ctx:frame(plot,{Name="ChartCrosshair",Size=UDim2.fromOffset(1,1),BackgroundTransparency=.55,ZIndex=4,Visible=false,Active=false},"Muted")
			marker=ctx:frame(plot,{Name="ChartHoverMarker",Size=UDim2.fromOffset(8,8),ZIndex=4,Visible=false,Active=false},"Primary");ctx:radius(marker,4);ctx:stroke(marker,"Text")
			hoverTip=ctx:text(plot,"",{Name="ChartHoverTooltip",Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(118,28),TextSize=11,TextWrapped=true,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=0,ZIndex=5,Active=false,Visible=false},"Text")
			ctx:bind(hoverTip,"BackgroundColor3","Elevated");ctx:radius(hoverTip,6);ctx:stroke(hoverTip,"Border");if ctx.pad then ctx:pad(hoverTip,6) end
		end
		cursor.Size=UDim2.fromOffset(1,math.max(1,plotBottom-plotTop))
	end
	queue=function()
		if pending or dead then return end
		pending=true;task.defer(function() pending=false;if not dead then draw() end end)
	end
	local function fmt(value,interpolated)
		if type(o.HoverFormatter)=="function" then local ok,result=pcall(o.HoverFormatter,value,interpolated);if ok and result~=nil then return tostring(result) end end
		if interpolated then return (string.format("%.2f",value):gsub("0+$",""):gsub("%.$","")) end
		return tostring(value)
	end
	local function pointLabel(point,index) local r=point.r;return tostring(r.t.label or r.t.Label or r.t.date or index) end
	-- Uniformly spaced data means direct indexing, not a linear nearest-point
	-- search on every motion event. The y and value interpolation use the same
	-- monotone Hermite function as smooth(), so affine y scaling agrees.
	local function evaluate(track,x)
		local pts=track.Points;local n=#pts;local first,last=pts[1],pts[n]
		if n==1 or x<=first.x then return first.x,first.y,first.r.v,1,1,1,false,pointLabel(first,1) end
		if x>=last.x then return last.x,last.y,last.r.v,n,n,n,false,pointLabel(last,n) end
		local u=(x-first.x)/(last.x-first.x)*(n-1);local index=math.min(n-1,math.floor(u)+1);local f=u-(index-1)
		local a,b=pts[index],pts[index+1]
		if f<1e-8 then return a.x,a.y,a.r.v,index,index,index,false,pointLabel(a,index) end
		if 1-f<1e-8 then return b.x,b.y,b.r.v,index+1,index+1,index+1,false,pointLabel(b,index+1) end
		local p,q=pts[math.max(1,index-1)],pts[math.min(n,index+2)]
		local y=curve(p.y,a.y,b.y,q.y,f);local value=curve(p.r.v,a.r.v,b.r.v,q.r.v,f)
		return x,y,value,f<.5 and index or index+1,index,index+1,true,pointLabel(a,index).." – "..pointLabel(b,index+1)
	end
	local function renderHover(x,markerX,y,text,readout,lineCount,showCursor,showMarker)
		if not cursor or not marker or not hoverTip then return false end
		local w,ht=plot.AbsoluteSize.X,plot.AbsoluteSize.Y
		cursor.Position=UDim2.fromOffset(x,plotTop);cursor.Visible=showCursor
		marker.Position=UDim2.fromOffset(markerX-4,y-4);marker.Visible=showMarker
		local tw=math.min(lineCount>1 and 218 or 180,w);local th=math.min(24+lineCount*16,ht)
		local tx=x+12;if tx+tw>w then tx=x-tw-12 end
		local ty=y-th-7;if ty<0 then ty=y+10 end
		if tooltipW~=tw or tooltipH~=th then tooltipW,tooltipH=tw,th;hoverTip.Size=UDim2.fromOffset(tw,th) end;hoverTip.Position=UDim2.fromOffset(math.clamp(tx,0,math.max(0,w-tw)),math.clamp(ty,0,math.max(0,ht-th)))
		if hoverTip.Text~=text then hoverTip.Text=text end;if not hoverTip.Visible then hoverTip.Visible=true end;if tip.Text~=readout then tip.Text=readout end
		return true
	end
	local function setState(x,y,value,index,leftIndex,rightIndex,interpolated,seriesIndex,label)
		hoverState.Active=true;hoverState.X=x;hoverState.Y=y;hoverState.Value=value;hoverState.Index=index;hoverState.LeftIndex=leftIndex;hoverState.RightIndex=rightIndex;hoverState.Interpolated=interpolated;hoverState.SeriesIndex=seriesIndex;hoverState.Label=label
	end
	local function nearest(x,y)
		local best,bestIndex,dist=nil,nil,math.huge
		for i,p in ipairs(hits) do
			local dx,dy=x-p.x,y-p.y
			if p.a and abs(dx)<=p.a and abs(dy)<=p.b then return p,i end
			local d=dx*dx+dy*dy;if d<dist then best,bestIndex,dist=p,i,d end
		end
		return best,bestIndex
	end
	local function inspectDiscrete(index,seriesIndex,selectIt)
		if dead or not visible() then return false end
		local p,track
		if smoothChart then
			if seriesIndex==nil then track=tracks[1] else for _,candidate in ipairs(tracks) do if candidate.SeriesIndex==seriesIndex then track=candidate;break end end end
			p=track and track.Points[index]
		else p=hits[index] end
		if not p then return false end
		local raw=p.r;local label=track and pointLabel(p,index) or raw.label
		local text=(track and (track.Name..": ") or "")..fmt(raw.v,false)
		setState(p.x,p.y,raw.v,index,index,index,false,track and track.SeriesIndex or 1,label)
		hoverState.Discrete=true;hoverState.Count=0;hoverState.Boundary=false
		renderHover(p.x,p.x,p.y,label.."\n"..text,label.." · "..text,1,smoothChart or kind=="BarChart" or kind=="DepthChart" or kind=="CandlestickChart",kind~="TreemapChart" and kind~="GaugeChart")
		if selectIt then ctx:emit(o.OnSelect or o.onSelect,raw.t,raw.v,raw.label) end
		return true
	end
	function h:InspectPoint(index,seriesIndex) return inspectDiscrete(math.floor(num(index,0)),seriesIndex,false) end
	function h:SelectPoint(index,seriesIndex) return inspectDiscrete(math.floor(num(index,0)),seriesIndex,true) end
	function h:HideHover() hideHover() end
	function h:GetHover()
		if not hoverState.Active then return nil end
		local out=table.clone(hoverState);out.Series={}
		for i=1,hoverState.Count or 0 do out.Series[i]=table.clone(hoverSeries[i]) end
		return out
	end
	function h:HoverAt(x,y)
		if dead or not visible() or not num(x,nil) or not num(y,nil) then return false end
		if continuous and tracks[1] then
			x=math.clamp(x,plotLeft,plotRight)
			if hoverState.Active and not hoverState.Discrete and hoverState.X==x then return true end
			local px,py,value,index,li,ri,approx,label=evaluate(tracks[1],x)
			setState(x,py,value,index,li,ri,approx,tracks[1].SeriesIndex,label);hoverState.Discrete=false;hoverState.Count=#tracks;hoverState.Boundary=abs(px-x)>1e-6
			local header=(approx and "Interpolated · " or hoverState.Boundary and "Boundary sample · " or "")..label
			local text=header;local readout=header
			for j,track in ipairs(tracks) do
				local v,est,sampleX
				if j==1 then v,est,sampleX=value,approx,px else local sx,_,v2,_,_,_,est2=evaluate(track,x);v,est,sampleX=v2,est2,sx end
				local row=hoverSeries[j];row.Value=v;row.Interpolated=est;row.Boundary=abs(sampleX-x)>1e-6
				local line=track.Name..": "..(est and "≈ " or "")..fmt(v,est)..(row.Boundary and " (boundary)" or "")
				text=text.."\n"..line;readout=readout.."  |  "..line
			end
			return renderHover(x,px,py,text,readout,#tracks,true,true)
		end
		local best,index=nearest(x,y);if not best then return false end
		setState(best.x,best.y,best.r.v,index,index,index,false,1,best.r.label)
		hoverState.Discrete=true;hoverState.Count=0;hoverState.Boundary=false
		if center and center.Parent then center.Text=tostring(best.r.v) end
		return renderHover(best.x,best.x,best.y,best.s,best.s,1,smoothChart or kind=="BarChart" or kind=="DepthChart" or kind=="CandlestickChart",kind~="TreemapChart" and kind~="GaugeChart")
	end
	local function point(input,selectIt)
		if not input.Position then return end
		local x=input.Position.X-plot.AbsolutePosition.X;local y=input.Position.Y-plot.AbsolutePosition.Y
		if not h:HoverAt(x,y) then return end
		-- Clicking reports an actual supplied record, even while the displayed
		-- hover point between records is an interpolated estimate.
		if selectIt then local best=nearest(x,y);if best then ctx:emit(o.OnSelect or o.onSelect,best.r.t,best.r.v,best.r.label) end end
	end
	plot.Active=true;plot.Selectable=true
	ctx:connect(root,plot.MouseLeave,hideHover)
	ctx:connect(root,plot.InputChanged,function(i) if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then point(i,false) end end)
	ctx:connect(root,plot.InputBegan,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then point(i,true) end end)
	-- Keyboard/gamepad focus owns one temporary input connection, no idle
	-- global listener or per-frame loop. Exact supplied points are selected.
	ctx:connect(root,plot.SelectionGained,function()
		stopKeys();if not visible() then return end
		keyIndex=1;h:InspectPoint(keyIndex)
		local service=game:GetService("UserInputService")
		keyConnection=service.InputBegan:Connect(function(input,processed)
			if not visible() or dead then stopKeys();hideHover();return end
			local count=smoothChart and tracks[1] and #tracks[1].Points or #hits;if count<=0 then return end
			local key=input.KeyCode
			if key==Enum.KeyCode.Left or key==Enum.KeyCode.DPadLeft then keyIndex=math.max(1,keyIndex-1);h:InspectPoint(keyIndex)
			elseif key==Enum.KeyCode.Right or key==Enum.KeyCode.DPadRight then keyIndex=math.min(count,keyIndex+1);h:InspectPoint(keyIndex)
			elseif key==Enum.KeyCode.Return or key==Enum.KeyCode.ButtonA then h:SelectPoint(keyIndex) end
		end)
	end)
	ctx:connect(root,plot.SelectionLost,function() stopKeys();hideHover() end)
	ctx:connect(root,plot:GetPropertyChangedSignal("AbsoluteSize"),queue)
	ctx:connect(root,root:GetPropertyChangedSignal("AbsoluteSize"),function() layoutHeader();queue() end)
	local ancestor=root
	while ancestor do
		if ancestor.IsA then
			if ancestor:IsA("GuiObject") then ctx:connect(root,ancestor:GetPropertyChangedSignal("Visible"),function() if not visible() then stopKeys();hideHover() end;queue() end) end
			if ancestor:IsA("ScreenGui") then ctx:connect(root,ancestor:GetPropertyChangedSignal("Enabled"),function() if not visible() then stopKeys();hideHover() end;queue() end) end
		end
		ancestor=ancestor.Parent
	end
	if kind=="AreaChart" then ctx:connect(root,root:GetPropertyChangedSignal("BackgroundColor3"),queue) end
	ctx:connect(root,root.Destroying,function() dead=true;stopKeys();hideHover();table.clear(hits);table.clear(tracks) end)
	function h:SetData(d) data=d;revision+=1;queue() end
	function h:GetTimeframe() return currentTimeframe end
	function h:SetTimeframe(key)
		if not timeframes or not timeframes[key] then return false end
		if currentTimeframe==key and data==timeframes[key] then return true end
		currentTimeframe=key;data=timeframes[key];revision+=1
		for k,b in pairs(buttons) do b.BackgroundTransparency=k==key and 0 or 1;ctx:bind(b,"BackgroundColor3",k==key and "Secondary" or "Background");ctx:bind(b,"TextColor3",k==key and "Text" or "Muted") end
		queue();ctx:emit(o.OnTimeframeChanged,key);return true
	end
	function h:Destroy() dead=true;stopKeys();hideHover();root:Destroy();table.clear(hits);table.clear(tracks) end
	queue();return h
end
for _,k in ipairs({"AreaChart","BarChart","LineChart","DonutChart","RadialChart","HeatmapChart","CandlestickChart","DepthChart","RadarChart","FunnelChart","GaugeChart","TreemapChart"}) do
	local name=k
	M[name]=function(ctx,parent,opts) return make(name,ctx,parent,opts) end
end
return M
