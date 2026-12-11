local shared=game.ReplicatedStorage:WaitForChild("Chrono")
local cfg=require(shared.Config)
local models=require(shared.Models)
local player=game.Players.LocalPlayer
local collection=player:WaitForChild("Collection")
local placement=shared:WaitForChild("Placement")
local finish=shared:WaitForChild("FinishHatch")
local run=game:GetService("RunService")
local rgb=Color3.fromRGB
local ink,paper,mint,muted=rgb(23,48,48),rgb(245,239,216),rgb(151,233,200),rgb(186,208,198)
local gui=Instance.new("ScreenGui")
gui.Name="ExpeditionJournal"
gui.ResetOnSpawn=false
gui.Parent=player:WaitForChild("PlayerGui")
local function node(kind,name,parent,pos,size,color)
	local n=Instance.new(kind)
	n.Name=name
	n.Position=pos
	n.Size=size
	n.BackgroundColor3=color or ink
	n.BorderSizePixel=0
	n.Parent=parent
	if kind~="ScrollingFrame" and kind~="ViewportFrame" then
		local c=Instance.new("UICorner")
		c.CornerRadius=UDim.new(0,8)
		c.Parent=n
	end
	return n
end
local off,box=UDim2.fromOffset,UDim2.new
local function words(kind,name,parent,str,pos,size,bg,color,fontSize)
	local n=node(kind,name,parent,pos,size,bg)
	n.Text=str
	n.TextSize=fontSize or 15
	n.TextColor3=color or paper
	n.Font=Enum.Font.GothamMedium
	n.TextWrapped=true
	if not bg then n.BackgroundTransparency=1 end
	return n
end
local function label(name,parent,str,pos,size,color,fontSize)
	return words("TextLabel",name,parent,str,pos,size,nil,color,fontSize)
end
local function button(name,parent,str,pos,size,bg,color)
	return words("TextButton",name,parent,str,pos,size,bg or mint,color or ink)
end
local function modal(name,width,height)
	local shell=node("Frame",name,gui,UDim2.fromScale(.5,.5),box(.94,0,.91,0),ink)
	shell.AnchorPoint=Vector2.new(.5,.5)
	shell.Active=true
	local limit=Instance.new("UISizeConstraint")
	limit.MaxSize=Vector2.new(width,height)
	limit.Parent=shell
	shell.Visible=false
	return shell
end
local balance=words("TextLabel","Economy",gui,"",off(10,8),off(153,36),ink,paper)
local book=button("Collection",gui,"Коллекция",off(172,8),off(135,36))
local hint=words("TextLabel","Hint",gui,"",box(.5,-135,1,-39),off(270,32),ink,paper,13)
local idle=if game:GetService("UserInputService").TouchEnabled then "В зелёной зоне коснитесь экрана: старт и стоп скиллчека" else "В зелёной зоне кликните: старт и стоп скиллчека"
local counter=0
local Journal={}
function Journal.hint(str)
	counter+=1
	local stamp=counter
	hint.Text=str
	task.delay(2.4,function() if counter==stamp then hint.Text=idle end end)
end
hint.Text=idle
local function money() balance.Text=("%d мон.   +%d/с"):format(player:GetAttribute("Cash") or 0, player:GetAttribute("Rate") or 0) end
player:GetAttributeChangedSignal("Cash"):Connect(money)
player:GetAttributeChangedSignal("Rate"):Connect(money)
money()

local bag=modal("Inventory",540,410)
label("Title",bag,"Коллекция",off(14,7),off(115,34),paper,20)
local sorting=button("Sort",bag,"По доходу",box(1,-158,0,9),off(105,31),rgb(62,95,88),paper)
local close=button("Close",bag,"×",box(1,-44,0,9),off(34,31))
local scroll=node("ScrollingFrame","Items",bag,off(10,49),box(1,-20,1,-99),ink)
scroll.ScrollBarThickness=4
scroll.CanvasSize=off(0,0)
local rows=Instance.new("UIListLayout",scroll)
rows.Padding=UDim.new(0,4)
rows.SortOrder=Enum.SortOrder.LayoutOrder
local action=button("Place",bag,"Выберите экземпляр",box(0,12,1,-44),box(1,-24,0,35))
local empty=label("Empty",bag,"Здесь появится первое существо. Поймайте яйцо в долине.",box(.1,0,.32,0),box(.8,0,.3,0),muted)
local selected=nil
local byIncome=true
local function preview(parent,name,pos,size,model)
	local viewport=node("ViewportFrame",name,parent,pos,size)
	viewport.BackgroundTransparency=1
	viewport.Ambient=rgb(194,199,186)
	viewport.LightColor=rgb(255,235,203)
	viewport.LightDirection=Vector3.new(-1,-1,-.4)
	model.Parent=viewport
	model:PivotTo(CFrame.identity)
	local pivot,extent=model:GetBoundingBox()
	local cam=Instance.new("Camera")
	cam.FieldOfView=31
	local mid=pivot.Position
	cam.CFrame=CFrame.lookAt(mid+Vector3.new(1,.54,-1.45).Unit*extent.Magnitude*1.72,mid)
	cam.Parent=viewport
	viewport.CurrentCamera=cam
	return viewport
end
local function attrs(e)
	return (if e:GetAttribute("Gold") then "Золото" else "Обычный").."  ·  "..tostring(e:GetAttribute("Size"))
end
local function selection()
	local item=selected and collection:FindFirstChild(selected)
	local used=0
	for _,entry in collection:GetChildren() do
		if entry:GetAttribute("Slot")>0 then used+=1 end
	end
	if not item then
		action.Text="Выберите экземпляр"
	elseif item:GetAttribute("Slot")>0 then
		action.Text="Вернуть в инвентарь"
	elseif used>=cfg.Pens then
		action.Text="Загон полон • сначала верните зверя"
	else
		action.Text="Разместить в загоне"
	end
	for _,r in scroll:GetChildren() do
		if r:IsA("TextButton") then r.BackgroundColor3=if r.Name==selected then rgb(65,105,93) else rgb(40,70,66) end
	end
end
local page=1
local pageSize=20
local previous=button("Previous",bag,"‹",off(10,0),off(30,26))
local nextPage=button("Next",bag,"›",off(42,0),off(30,26))
local function refresh()
	local entries=collection:GetChildren()
	book.Text="Коллекция  ·  "..#entries
	if not bag.Visible then return end
	table.sort(entries,function(a,b)
		local av=if byIncome then a:GetAttribute("Income") else cfg.Species[a.Value].Tier
		local bv=if byIncome then b:GetAttribute("Income") else cfg.Species[b.Value].Tier
		if av==bv then return a.Name<b.Name end
		return av>bv
	end)
	page=math.clamp(page,1,math.max(1,math.ceil(#entries/pageSize)))
	local paging=#entries>pageSize
	previous.Visible=paging
	nextPage.Visible=paging
	previous.Position=box(0,10,1,-74)
	nextPage.Position=box(0,46,1,-74)
	scroll.Size=box(1,-20,1,if paging then -128 else -99)
	empty.Visible=#entries==0
	for _,r in scroll:GetChildren() do if r:IsA("TextButton") then r:Destroy() end end
	local first=(page-1)*pageSize+1
	for i=first,math.min(first+pageSize-1,#entries) do
		local e=entries[i]
		local spec=cfg.Species[e.Value]
		local row=button(e.Name,scroll,"",off(0,0),box(1,-6,0,62),rgb(40,70,66))
		row.LayoutOrder=i
		preview(row,"Animal",off(0,0),off(60,62),models.pet(spec,e:GetAttribute("Gold")))
		local heading=label("Name",row,spec.Name.."  ·  +"..e:GetAttribute("Income").."/с",off(61,1),box(1,-66,0,26),paper,15)
		heading.TextXAlignment=Enum.TextXAlignment.Left
		local where=if e:GetAttribute("Slot")>0 then "Загон "..e:GetAttribute("Slot") else "В сумке"
		local detail=label("Details",row,cfg.Rarities[spec.Tier].."  ·  "..attrs(e).."  ·  "..where,off(61,26),box(1,-66,0,34),cfg.Colors[spec.Tier],12)
		detail.TextXAlignment=Enum.TextXAlignment.Left
		row.Activated:Connect(function() selected=e.Name selection() end)
	end
	scroll.CanvasSize=off(0,math.min(pageSize,#entries-first+1)*66)
	selection()
end
previous.Activated:Connect(function() page-=1 scroll.CanvasPosition=Vector2.zero refresh() end)
nextPage.Activated:Connect(function() page+=1 scroll.CanvasPosition=Vector2.zero refresh() end)
local function watch(entry) entry:GetAttributeChangedSignal("Slot"):Connect(refresh) end
for _,e in collection:GetChildren() do watch(e) end
collection.ChildAdded:Connect(function(e) watch(e) refresh() end)
collection.ChildRemoved:Connect(refresh)
sorting.Activated:Connect(function() byIncome=not byIncome sorting.Text=if byIncome then "По доходу" else "По редкости" page=1 refresh() end)
close.Activated:Connect(function() bag.Visible=false end)
action.Activated:Connect(function()
	local item=selected and collection:FindFirstChild(selected)
	if item then placement:FireServer(item.Name,item:GetAttribute("Slot")==0) end
end)
local reveal=modal("Hatch",580,560)
reveal.BackgroundTransparency=1
reveal.Active=false
local roll=label("Luck",reveal,"",box(0,0,.08,0),box(1,0,.16,0),mint,40)
local rollScale=Instance.new("UIScale",roll)
roll.AnchorPoint=Vector2.new(.5,.5)
roll.Position=UDim2.fromScale(.5,.16)
local odds=label("Odds",reveal,"",box(0,0,0,0),box(1,0,.10,0),paper,34)
local name=label("Name",reveal,"",box(0,0,.10,0),box(1,0,.09,0),paper,25)
local rarity=label("Rarity",reveal,"",box(0,0,.19,0),box(1,0,.08,0),paper,21)
local income=label("Income",reveal,"",box(0,0,.62,0),box(1,0,.09,0),mint,28)
local detail=label("Stats",reveal,"",box(0,0,.71,0),box(1,0,.16,0),paper,13)
local rewardLabels={odds,name,rarity,income,detail}
for _,title in {roll,odds,name,rarity,income,detail} do
	title.Font=Enum.Font.GothamBlack
	title.TextStrokeColor3=rgb(15,26,32)
	title.TextStrokeTransparency=.12
	title.ZIndex=4
end
local tap=Instance.new("TextButton",gui)
tap.Name="HatchInput"
tap.Size=UDim2.fromScale(1,1)
tap.BackgroundTransparency=1
tap.Text=""
tap.AutoButtonColor=false
tap.Visible=false
reveal.ZIndex=2
local skip=button("Skip",reveal,"Ускорить",box(.5,-64,1,-38),off(128,31))
skip.ZIndex=5
local tween=game:GetService("TweenService")
local debris=game:GetService("Debris")
local current
local render
local viewport
local stage
local diceRandom=Random.new()
local hatchTime,pauseTime=2.25,.4
local elapsed=0

local function hatchSound(file,speed,volume)
	local sound=Instance.new("Sound",gui)
	sound.SoundId="rbxasset://sounds/"..file
	sound.PlaybackSpeed=speed
	sound.Volume=volume
	sound:Play()
	debris:AddItem(sound,2)
end

local function burst(parent,center,color,count)
	for i=1,count do
		local angle=i*2*math.pi/count
		local size=if i%2==0 then Vector2.new(90,5) else Vector2.new(135,10)
		local ray=node("Frame","LightRay",parent,UDim2.fromScale(center.X,center.Y),off(size.X,size.Y),color)
		ray.AnchorPoint=Vector2.new(.07,.5)
		ray.Rotation=math.deg(angle)
		ray.BackgroundTransparency=.22
		local fade=Instance.new("UIGradient",ray)
		fade.Transparency=NumberSequence.new(.04,1)
		tween:Create(ray,TweenInfo.new(.48,Enum.EasingStyle.Quad),{
			Position=box(center.X,math.cos(angle)*73,center.Y,math.sin(angle)*73),
			BackgroundTransparency=1,
		}):Play()
		debris:AddItem(ray,.5)
	end
end

local pipLayouts={{5},{1,9},{1,5,9},{1,3,7,9},{1,3,5,7,9},{1,3,4,6,7,9}}
local function die(parent,x)
	local face=node("Frame","Die",parent,box(x,0,.5,0),UDim2.fromScale(.17,.17),rgb(255,199,83))
	face.AnchorPoint=Vector2.new(.5,.5)
	face.ZIndex=2
	local ratio=Instance.new("UIAspectRatioConstraint",face)
	ratio.AspectRatio=1
	local edge=Instance.new("UIStroke",face)
	edge.Color=rgb(255,239,177)
	edge.Thickness=3
	local gradient=Instance.new("UIGradient",face)
	gradient.Rotation=55
	gradient.Color=ColorSequence.new(rgb(255,255,218),rgb(220,115,40))
	local dots={}
	for i=1,9 do
		local p=node("Frame","Pip",face,UDim2.fromScale(.24+(i-1)%3*.26,.24+math.floor((i-1)/3)*.26),UDim2.fromScale(.13,.13),rgb(81,48,31))
		p.AnchorPoint=Vector2.new(.5,.5)
		p.ZIndex=3
		dots[i]=p
	end
	return face,dots
end
local function hud()
	local visible=not reveal.Visible and not bag.Visible
	book.Visible=visible
	balance.Visible=visible
	hint.Visible=visible
end
bag:GetPropertyChangedSignal("Visible"):Connect(hud)
reveal:GetPropertyChangedSignal("Visible"):Connect(hud)
local function endHatch()
	if render then render:Disconnect() render=nil end
	local tint=roll:FindFirstChildOfClass("UIGradient")
	if tint then tint:Destroy() end
	if viewport then viewport:Destroy() viewport=nil end
	if stage then stage:Destroy() stage=nil end
	reveal.Visible=false
	tap.Visible=false
	current=nil
end
local function chances(p)
	local reciprocal=1/p
	if math.abs(reciprocal-math.round(reciprocal))<.00001 then return "1 из "..math.round(reciprocal) end
	local rounded=string.format("%.2f",reciprocal):gsub("%.?0+$",""):gsub("%.",",")
	return "≈ 1 из "..rounded
end
local function unveil()
	local item=current
	if not item or item.Shown then return end
	item.Shown=true
	local spec=cfg.Species[item.Species]
	if render then render:Disconnect() render=nil end
	stage:ClearAllChildren()
	local pet=models.pet(spec,item.Gold)
	viewport=preview(stage,"Pet",box(0,0,.26,0),box(1,0,.38,0),pet)
	viewport.ZIndex=3
	viewport.CurrentCamera.FieldOfView=21
	local color=if item.Gold then rgb(255,206,93) else cfg.Colors[spec.Tier]
	burst(stage,Vector2.new(.5,.5),color,8+spec.Tier*3)
	for i=1,7+spec.Tier*5 do
		local angle=diceRandom:NextNumber(0,2*math.pi)
		local distance=diceRandom:NextNumber(48,85+spec.Tier*18)
		local spark=node("Frame","ShellSpark",stage,UDim2.fromScale(.5,.5),off(5+i%4,5+i%4),if i%3==0 then paper else color)
		spark.ZIndex=4
		tween:Create(spark,TweenInfo.new(.3+.10*spec.Tier,Enum.EasingStyle.Quad),{
			Position=box(.5,math.cos(angle)*distance,.5,math.sin(angle)*distance),
			Rotation=150+i*13,BackgroundTransparency=1,
		}):Play()
	end
	hatchSound("impact_explosion_03.mp3",1.65-spec.Tier*.15,.28+spec.Tier*.045)
	if spec.Tier>=3 then hatchSound("volume_slider.ogg",1+spec.Tier*.16,.45) end
	local start=time()
	render=run.RenderStepped:Connect(function()
		local t=time()-start
		pet:PivotTo(CFrame.new(0,.1*math.sin(t*5),0)*CFrame.Angles(0,-.45*math.exp(-t*4)+.11*math.sin(t*2),0))
	end)
	name.Text=spec.Name
	name.TextColor3=cfg.Colors[spec.Tier]
	roll.Visible=false
	odds.Text=chances(item.Chance)
	rarity.Text=cfg.Rarities[spec.Tier]
	rarity.TextColor3=cfg.Colors[spec.Tier]
	income.Text="+"..item.Income.."/с"
	detail.Text=item.Size.."\n"..(if item.Gold then "Мутация: Золото" else "Мутация: —")..("\nШанс: %.2f%% при ×%d"):format(item.Chance*100,item.Luck)
	for i,title in rewardLabels do
		title.Visible=true
		title.TextTransparency=1
		title.TextStrokeTransparency=1
		tween:Create(title,TweenInfo.new(.20,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,false,(i-1)*.045),{TextTransparency=0,TextStrokeTransparency=.12}):Play()
	end
	skip.Text="Закрыть"
	finish:FireServer()
	if (player:GetAttribute("Rate") or 0)==0 then
		Journal.hint("Коллекция → выберите зверя → разместите в загоне")
	end
	task.delay(4,function() if current==item then endHatch() end end)
end
function Journal.hatch(item)
	endHatch()
	current=item
	bag.Visible=false
	reveal.Visible=true
	tap.Visible=true
	for _,title in rewardLabels do title.Visible=false end
	roll.Visible=true
	roll.Text="☘  Удача ×1  ☘"
	roll.TextColor3=mint
	rollScale.Scale=1
	skip.Text="Ускорить"
	local spec=cfg.Species[item.Species]
	local zone=cfg.Biomes[1]
	for _,z in cfg.Biomes do if z.Id==spec.Biome then zone=z end end
	local shell=models.egg(nil,CFrame.identity,if item.FireEgg then rgb(255,89,29) else zone.Shell)
	stage=Instance.new("Frame",reveal)
	stage.Name="RevealEffects"
	stage.Size=UDim2.fromScale(1,1)
	stage.BackgroundTransparency=1
	viewport=preview(stage,"Shell",box(.15,0,.29,0),box(.7,0,.43,0),shell)
	viewport.ZIndex=3
	viewport.Visible=false
	viewport.CurrentCamera.FieldOfView=24
	local cracks={}
	local points={Vector3.new(.42,1.5,-1.03),Vector3.new(.24,.99,-1.4),Vector3.new(.59,.59,-1.45),Vector3.new(.22,.15,-1.62),Vector3.new(.49,-.28,-1.55),Vector3.new(.13,-.83,-1.49)}
	for i=1,#points-1 do
		local a,b=points[i],points[i+1]
		local crack=models.part(shell,"Crack",Vector3.new(.072,.072,(b-a).Magnitude+.05),CFrame.lookAt((a+b)/2,b),ink)
		crack.Transparency=1
		cracks[i]=crack
	end
	local diceGroup=Instance.new("CanvasGroup",stage)
	diceGroup.Name="Dice"
	diceGroup.Size=UDim2.fromScale(1,1)
	diceGroup.BackgroundTransparency=1
	local dice={}
	local count=diceRandom:NextInteger(1,3)
	for i=1,count do
		local x=.5+(i-(count+1)/2)*.19
		local face,dots=die(diceGroup,x)
		dice[i]={Face=face,Dots=dots,X=x,Result=diceRandom:NextInteger(1,6)}
	end
	local lastFace=dice[count].Face
	local result=label("Multiplier",lastFace,"×"..item.Luck,UDim2.fromScale(0,0),UDim2.fromScale(1,1),ink,28)
	result.Font=Enum.Font.GothamBlack
	result.ZIndex=4
	result.Visible=false
	local luckStart=time()
	local luckTime=.92
	local faded=false
	local oldLuck=1
	local pulse
	local colors={mint,rgb(113,225,249),rgb(166,165,255),rgb(255,207,93),rgb(255,169,240)}
	local rainbow=Instance.new("UIGradient",roll)
	rainbow.Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,rgb(255,139,209)),
		ColorSequenceKeypoint.new(.5,rgb(255,226,137)),
		ColorSequenceKeypoint.new(1,rgb(139,236,255)),
	})
	rainbow.Enabled=false
	elapsed=0
	local suspense
	render=run.RenderStepped:Connect(function(dt)
		local luckElapsed=time()-luckStart
		if luckElapsed<luckTime then
			local t=luckElapsed/luckTime
			for i,d in dice do
				local p=math.clamp((t-(i-1)*.055)/.49,0,1)
				d.Face.Position=box(d.X,0,.47,-46*math.sin(p*math.pi))
				d.Face.Rotation=math.sin(p*9)*30*(1-p)
				local value=if p==1 then d.Result else 1+(math.floor(p*14)+i)%6
				for j,pip in d.Dots do pip.Visible=(i~=count or t<.58) and table.find(pipLayouts[value],j)~=nil end
			end
			local index=1
			for i,entry in cfg.Luck do
				if entry[1]<=item.Luck and t>=math.min(.58,(i-1)*.145) then index=i end
			end
			local value=cfg.Luck[index][1]
			if oldLuck~=value then
				oldLuck=value
				roll.Text="☘  Удача ×"..value.."  ☘"
				roll.TextColor3=if value>=10 then Color3.new(1,1,1) else colors[index]
				rainbow.Enabled=value>=10
				if pulse then pulse:Cancel() end
				rollScale.Scale=1.16
				pulse=tween:Create(rollScale,TweenInfo.new(.17),{Scale=1})
				pulse:Play()
				burst(stage,Vector2.new(.5,.16),colors[index],if value>=5 then 15 else 7)
			end
			result.Visible=t>=.58
			if t>=.72 and not faded then
				faded=true
				tween:Create(diceGroup,TweenInfo.new(luckTime*.27),{GroupTransparency=1}):Play()
			end
			return
		end
		if diceGroup.Parent then
			diceGroup:Destroy()
			roll.Visible=false
			rainbow:Destroy()
			viewport.Visible=true
		end
		elapsed+=dt
		local t=math.clamp(elapsed/hatchTime,0,1)
		if t==1 then
			suspense=suspense or time()
			if time()-suspense>=pauseTime then unveil() return end
		end
		for i,crack in cracks do
			if t>=.25+i*.12 and crack.Transparency==1 then
				crack.Transparency=0
				hatchSound("action_jump_land.mp3",1.55-i*.12,.34)
			end
		end
		local wobble=if suspense then 0 else math.sin(t*32)*(.05+t*.10)
		shell:PivotTo(CFrame.Angles(0,wobble*.5,wobble))
		shell:ScaleTo(1+t*.10)
		for _,p in shell:GetChildren() do
			if p.Name=="Fleck" and t>.58 then p.Color=cfg.Colors[spec.Tier] end
		end
	end)
end
local function advanceHatch()
	if not current then return end
	if current.Shown then endHatch() return end
	if elapsed<hatchTime then elapsed=math.min(hatchTime,elapsed+.27) end
end
skip.Activated:Connect(advanceHatch)
tap.Activated:Connect(advanceHatch)
function Journal.blocked() return reveal.Visible or bag.Visible end
book.Activated:Connect(function()
	if reveal.Visible then return end
	bag.Visible=not bag.Visible
	refresh()
end)
refresh()
return Journal
