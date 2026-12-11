local shared=game.ReplicatedStorage:WaitForChild("Chrono")
local player=game.Players.LocalPlayer
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local cfg=require(shared:WaitForChild("Config"))
local throwEvent=shared:WaitForChild("Throw")
local pickEvent=shared:WaitForChild("Pick")
local view=shared:WaitForChild("HookView")
local aimEvent=shared:WaitForChild("Aim")
local upgradeEvent=shared:WaitForChild("UpgradeTir")
local ui=require(script.Parent:WaitForChild("Journal"))
local rgb=Color3.fromRGB
local settings=cfg.Throw
local ink,paper,mint=rgb(23,48,48),rgb(245,239,216),rgb(151,233,200)

local overlay=Instance.new("ScreenGui")
overlay.Name="ThrowView"
overlay.ResetOnSpawn=false
overlay.Parent=player:WaitForChild("PlayerGui")
local function frame(name,parent,pos,size,color)
	local f=Instance.new("Frame")
	f.Name=name
	f.Position=pos
	f.Size=size
	f.BackgroundColor3=color or ink
	f.BorderSizePixel=0
	f.Parent=parent
	return f
end
local function text(name,parent,str,pos,size,fontSize)
	local t=Instance.new("TextLabel")
	t.Name=name
	t.Position=pos
	t.Size=size
	t.BackgroundTransparency=1
	t.TextColor3=paper
	t.TextStrokeTransparency=.4
	t.Font=Enum.Font.GothamBold
	t.TextSize=fontSize or 13
	t.Text=str
	t.Parent=parent
	return t
end
local function round(f,r)
	local c=Instance.new("UICorner")
	c.CornerRadius=UDim.new(0,r or 8)
	c.Parent=f
end

-- Сила и дальность под балансом.
local power=frame("Strength",overlay,UDim2.fromOffset(10,50),UDim2.fromOffset(297,30))
round(power)
local powerText=text("Value",power,"",UDim2.fromOffset(8,4),UDim2.new(1,-16,1,-8),14)
powerText.TextScaled=true

local function refresh()
	local strength=player:GetAttribute("Strength") or 0
	local range=cfg.range(strength)
	powerText.Text=("Сила %d  •  бросок до %d ст.  •  %s"):format(strength,math.floor(range),cfg.landing(range).Name)
end
player:GetAttributeChangedSignal("Strength"):Connect(refresh)
refresh()

-- Кнопка улучшения личного тира.
local upgrade=Instance.new("TextButton")
upgrade.Name="UpgradeTir"
upgrade.Position=UDim2.fromOffset(10,86)
upgrade.Size=UDim2.fromOffset(297,34)
upgrade.BorderSizePixel=0
upgrade.Font=Enum.Font.GothamBold
upgrade.TextScaled=true
upgrade.TextColor3=ink
upgrade.Parent=overlay
round(upgrade)
local upgradePad=Instance.new("UIPadding")
upgradePad.PaddingLeft=UDim.new(0,8)
upgradePad.PaddingRight=UDim.new(0,8)
upgradePad.PaddingTop=UDim.new(0,5)
upgradePad.PaddingBottom=UDim.new(0,5)
upgradePad.Parent=upgrade
local function refreshTir()
	local level=player:GetAttribute("Tir") or 1
	local cash=player:GetAttribute("Cash") or 0
	if level>=cfg.Training.MaxLevel then
		upgrade.Text=("Тир ур. %d • +%d силы/с • максимум"):format(level,cfg.trainGain(level))
		upgrade.BackgroundColor3=rgb(120,130,125)
		return
	end
	local cost=cfg.trainCost(level)
	upgrade.Text=("Тир ур. %d (+%d/с) → ур. %d (+%d/с) • %d мон."):format(level,cfg.trainGain(level),level+1,cfg.trainGain(level+1),cost)
	upgrade.BackgroundColor3=if cash>=cost then mint else rgb(140,150,145)
end
player:GetAttributeChangedSignal("Tir"):Connect(refreshTir)
player:GetAttributeChangedSignal("Cash"):Connect(refreshTir)
refreshTir()
upgrade.Activated:Connect(function() upgradeEvent:FireServer() end)

-- Скиллчек: изогнутая шкала из сегментов, бегунок ходит снизу вверх и обратно.
local skill=cfg.Skill
local bar=Instance.new("Frame")
bar.Name="SkillCheck"
bar.BackgroundTransparency=1
bar.AnchorPoint=Vector2.new(.5,.5)
bar.Position=UDim2.new(.5,170,.5,-10)
bar.Size=UDim2.fromOffset(200,320)
bar.Visible=false
bar.Parent=overlay
local RADIUS,SPAN,STEPS,THICK=280,math.rad(50),34,46
local center=Vector2.new(150-RADIUS,170)
local function angle(p) return -SPAN/2+p*SPAN end
local function spot(p)
	local a=angle(p)
	return center+Vector2.new(math.cos(a),-math.sin(a))*RADIUS
end
local function piece(name,p,width,length,color,z)
	local f=Instance.new("Frame")
	f.Name=name
	f.AnchorPoint=Vector2.new(.5,.5)
	local at=spot(p)
	f.Position=UDim2.fromOffset(at.X,at.Y)
	f.Size=UDim2.fromOffset(width,length)
	f.Rotation=-math.deg(angle(p))
	f.BackgroundColor3=color
	f.BorderSizePixel=0
	f.ZIndex=z
	f.Parent=bar
	return f
end
local step=RADIUS*SPAN/STEPS
local cells={}
for i=1,STEPS do
	local p=(i-.5)/STEPS
	piece("Outline",p,THICK+8,step+(if i==1 or i==STEPS then 8 else 1.5),Color3.new(0,0,0),1)
	cells[i]=piece("Cell",p,THICK,step+1.5,ink,2)
end
local arrow=piece("Pointer",0,THICK+26,7,Color3.new(1,1,1),4)
local arrowStroke=Instance.new("UIStroke")
arrowStroke.Thickness=2
arrowStroke.Parent=arrow
local multiplier=text("Multiplier",bar,"",UDim2.fromOffset(0,0),UDim2.fromOffset(160,40),30)
multiplier.AnchorPoint=Vector2.new(.5,1)
multiplier.TextStrokeTransparency=0
multiplier.ZIndex=5
local top=spot(1)
multiplier.Position=UDim2.fromOffset(top.X,top.Y-12)
local function paint(zoneCenter)
	for i,cell in cells do
		local p=(i-.5)/STEPS
		local d=math.abs(p-zoneCenter)
		cell.BackgroundColor3=if d<=skill.Perfect/2 then rgb(178,255,120)
			elseif d<=skill.Green/2 then rgb(70,235,90)
			elseif p<skill.Red or p>1-skill.Red then rgb(232,52,45)
			else rgb(46,70,80)
	end
end
local function setPointer(p)
	local at=spot(p)
	arrow.Position=UDim2.fromOffset(at.X,at.Y)
	arrow.Rotation=-math.deg(angle(p))
end
local function showGrade(name,dist)
	multiplier.Text=(name and name.."  " or "")..("×%g"):format(dist)
end

local phase="idle" -- idle → waiting → aiming → thrown → idle
local phaseAt=0
local aimStart,aimCenter=0,.5
local function setPhase(value)
	phase=value
	phaseAt=time()
end
local function hasTool()
	local char=player.Character
	return char~=nil and char:FindFirstChild("Гарпун")~=nil
end
local function stopAim()
	if phase~="aiming" then return end
	local p=cfg.pointer(math.min(time()-aimStart,skill.Timeout))
	setPointer(p)
	local grade=cfg.grade(p,aimCenter)
	showGrade(grade.Name,grade.Distance)
	setPhase("thrown")
	throwEvent:FireServer(p)
	task.delay(1.1,function() if phase~="aiming" then bar.Visible=false end end)
end
RunService.RenderStepped:Connect(function()
	if phase=="aiming" then
		local t=time()-aimStart
		if t>=skill.Timeout then stopAim() return end
		local p=cfg.pointer(t)
		setPointer(p)
		showGrade(nil,cfg.grade(p,aimCenter).Distance)
	elseif (phase=="waiting" and time()-phaseAt>3) or (phase=="thrown" and time()-phaseAt>4 and not bar.Visible) then
		-- Страховка: сервер не ответил.
		setPhase("idle")
	end
end)

-- Панель выбора яйца, пока крюк висит над локацией.
local pickPanel=frame("PickPanel",overlay,UDim2.new(.5,-160,0,92),UDim2.fromOffset(320,48))
round(pickPanel)
pickPanel.Visible=false
local pickTitle=text("Title",pickPanel,"",UDim2.fromOffset(0,4),UDim2.new(1,0,0,24),15)
local timer=frame("Timer",pickPanel,UDim2.new(0,10,1,-12),UDim2.new(1,-20,0,5),mint)

local hover=nil -- {Biome, Camera, View, Fov, Type, Started, Duration, Choice}
local frameConn
local highlight=Instance.new("Highlight")
highlight.FillColor=mint
highlight.FillTransparency=.45
highlight.OutlineColor=Color3.new(1,1,1)
highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
highlight.Enabled=false
highlight.Parent=workspace

-- Яйцо нужной локации под точкой экрана.
local function eggAt(pos)
	if not hover then return nil end
	local camera=workspace.CurrentCamera
	local ray=camera:ViewportPointToRay(pos.X,pos.Y)
	local filter=RaycastParams.new()
	filter.FilterType=Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances={player.Character}
	local hit=workspace:Raycast(ray.Origin,ray.Direction*400,filter)
	local egg=hit and hit.Instance.Parent
	if egg and egg.Name=="Egg" and egg:GetAttribute("Biome")==hover.Biome then return egg end
	-- Промах на пару пикселей: берём ближайшее яйцо к точке попадания.
	if hit then
		local best,dist=nil,6
		for _,model in workspace.Expedition:GetChildren() do
			if model.Name=="Egg" and model:GetAttribute("Biome")==hover.Biome then
				local d=(model:GetPivot().Position-hit.Position).Magnitude
				if d<dist then best,dist=model,d end
			end
		end
		return best
	end
end
local function pick(pos)
	local egg=eggAt(pos)
	if egg and hover and not hover.Choice then
		hover.Choice=egg
		pickEvent:FireServer(egg)
	end
end

local function returnCamera()
	if not hover then return end
	local saved=hover
	hover=nil
	pickPanel.Visible=false
	highlight.Enabled=false
	highlight.Adornee=nil
	if frameConn then frameConn:Disconnect() end
	local camera=saved.Camera
	local start=camera.CFrame
	local fov=camera.FieldOfView
	local elapsed=0
	frameConn=RunService.RenderStepped:Connect(function(dt)
		elapsed+=dt
		local t=math.clamp(elapsed/settings.CameraBlend,0,1)
		local alpha=t*t*(3-2*t)
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local offset=if root and saved.Root==root then root.Position-saved.RootStart else Vector3.zero
		camera.CFrame=start:Lerp(saved.View+offset,alpha)
		camera.FieldOfView=fov+(saved.Fov-fov)*alpha
		if t==1 then
			frameConn:Disconnect()
			frameConn=nil
			camera.CameraType=saved.Type
		end
	end)
end

view.OnClientEvent:Connect(function(kind,biome,focus,duration)
	if kind=="aim" then
		if phase~="waiting" then return end
		aimCenter=biome
		paint(aimCenter)
		aimStart=time()
		setPhase("aiming")
		bar.Visible=true
		return
	elseif kind=="grade" then
		setPointer(biome)
		showGrade(focus,duration)
		return
	elseif kind=="cancel" then
		setPhase("idle")
		bar.Visible=false
		return
	elseif kind=="end" then
		setPhase("idle")
		returnCamera()
		return
	end
	if kind~="hover" or hover then return end
	if frameConn then frameConn:Disconnect() frameConn=nil end
	local camera=workspace.CurrentCamera
	local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	hover={Biome=biome,Camera=camera,View=camera.CFrame,Fov=camera.FieldOfView,Type=camera.CameraType,
		Root=root,RootStart=root and root.Position,Started=time(),Duration=duration}
	local saved=hover
	local zoneName=biome
	for _,zone in cfg.Biomes do if zone.Id==biome then zoneName=zone.Name end end
	pickTitle.Text=zoneName.." • выберите яйцо"
	pickPanel.Visible=true
	camera.CameraType=Enum.CameraType.Scriptable
	local ground=Vector3.new(0,0,focus.Z)
	local target=CFrame.lookAt(Vector3.new(0,settings.CameraHeight,focus.Z+settings.CameraBack),ground)
	local age=0
	frameConn=RunService.RenderStepped:Connect(function(dt)
		if hover~=saved then return end
		age+=dt
		local t=math.clamp(age/settings.CameraBlend,0,1)
		local alpha=t*t*(3-2*t)
		camera.CFrame=saved.View:Lerp(target,alpha)
		camera.FieldOfView=saved.Fov+(settings.Fov-saved.Fov)*alpha
		timer.Size=UDim2.new(math.max(0,1-(time()-saved.Started)/saved.Duration),-20,0,5)
		local egg=if not saved.Choice and UIS.MouseEnabled then eggAt(UIS:GetMouseLocation()) else saved.Choice
		highlight.Adornee=egg
		highlight.Enabled=egg~=nil
	end)
end)
player.CharacterRemoving:Connect(function()
	setPhase("idle")
	bar.Visible=false
	returnCamera()
end)

-- Первый клик запускает скиллчек, второй останавливает бегунок и бросает.
UIS.InputBegan:Connect(function(input,used)
	if used then return end
	local mouse=input.UserInputType==Enum.UserInputType.MouseButton1
	local touch=input.UserInputType==Enum.UserInputType.Touch
	if not mouse and not touch then return end
	if hover then
		if mouse then pick(UIS:GetMouseLocation()) end
		return
	end
	if phase=="aiming" then stopAim() return end
	if phase~="idle" or ui.blocked() or not hasTool() then return end
	setPhase("waiting")
	aimEvent:FireServer()
end)
UIS.TouchTapInWorld:Connect(function(pos,used)
	if hover and not used then pick(pos) end
end)
shared:WaitForChild("Feedback").OnClientEvent:Connect(function(kind,data)
	if kind=="hatch" then ui.hatch(data) else ui.hint(data) end
end)
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false) end)
