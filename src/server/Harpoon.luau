local RunService=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local shared=game.ReplicatedStorage.Chrono
local cfg=require(shared.Config)
local models=require(shared.Models)
local v,rgb=Vector3.new,Color3.fromRGB
local Harpoon={}
local blue=rgb(72,231,213)
local bases={}
local function sound(parent,file,volume,speed,loop)
	local s=Instance.new("Sound")
	s.SoundId="rbxasset://sounds/"..file
	s.Volume=volume
	s.PlaybackSpeed=speed
	s.Looped=loop or false
	s.RollOffMaxDistance=75
	s.Parent=parent
	s:Play()
	Debris:AddItem(s,2.5)
	return s
end
function Harpoon.equip(character)
	if not character.Parent then character.AncestryChanged:Wait() end
	local human=character:WaitForChild("Humanoid",5)
	local hand=character:WaitForChild(if human and human.RigType==Enum.HumanoidRigType.R6 then "Right Arm" else "RightHand",5)
	if not human or not hand or not character.Parent or character:FindFirstChild("Гарпун") then return end
	local tool=Instance.new("Tool")
	tool.Name="Гарпун"
	tool.CanBeDropped=false
	tool.ManualActivationOnly=true
	tool.Grip=CFrame.new(0,-.18,.24)
	local handle=models.part(tool,"Handle",v(.48,.75,2.55),hand.CFrame,rgb(47,78,83))
	handle.Anchored=false
	handle.Massless=true
	handle.CanCollide=false
	handle.CanQuery=false
	local function fit(name,size,offset,col)
		local p=models.part(tool,name,size,handle.CFrame*CFrame.new(offset),col)
		p.Anchored=false
		p.Massless=true
		p.CanCollide=false
		p.CanQuery=false
		local weld=Instance.new("WeldConstraint")
		weld.Part0=handle
		weld.Part1=p
		weld.Parent=p
	end
	fit("Reel",v(.91,.67,.83),v(0,.15,.23),rgb(221,156,76))
	fit("Rail",v(.24,.23,2.8),v(0,.31,-.42),blue)
	local socket=Instance.new("Attachment")
	socket.Name="Muzzle"
	socket.Position=v(0,.29,-1.85)
	socket.Parent=handle
	local player=game.Players:GetPlayerFromCharacter(character)
	if not player then tool:Destroy() return end
	tool.Parent=player:WaitForChild("Backpack")
	human:EquipTool(tool)
end
local function animate(duration,step)
	local elapsed=0
	repeat
		elapsed+=RunService.Heartbeat:Wait()
		if step(math.min(elapsed/duration,1))==false then return false end
	until elapsed>=duration
	return true
end
local function holding(tool)
	local human=tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid")
	return tool.Handle.Parent~=nil and human~=nil and human.Health>0
end
local function recoil(tool)
	local rest=CFrame.new(0,-.18,.24)
	tool.Grip=rest*CFrame.new(0,0,.32)*CFrame.Angles(math.rad(-12),0,0)
	Tween:Create(tool,TweenInfo.new(.18),{Grip=rest}):Play()
end
-- Наконечник с шипами, следом и тросом от дула.
local function makeHook(tool,start)
	local muzzle=tool.Handle.Muzzle
	local tip=models.part(workspace,"Hook",v(.7,.7,2.4),CFrame.new(start),blue)
	tip.CanCollide=false
	tip.CanQuery=false
	tip.CanTouch=false
	tip.Material=Enum.Material.Neon
	local socket=Instance.new("Attachment",tip)
	local tail=Instance.new("Attachment",tip)
	tail.Position=v(0,0,1.1)
	local trail=Instance.new("Trail")
	trail.Attachment0=socket
	trail.Attachment1=tail
	trail.Lifetime=.2
	trail.FaceCamera=true
	trail.Color=ColorSequence.new(blue)
	trail.Transparency=NumberSequence.new(.2,1)
	trail.Parent=tip
	local barbs={}
	for _,side in {-1,1} do
		local barb=models.part(tip,"Barb",v(.3,.3,1.3),CFrame.new(start),blue)
		barb.CanCollide=false
		barb.CanQuery=false
		barb.Material=Enum.Material.Neon
		barbs[side]=barb
	end
	local glow=Instance.new("PointLight")
	glow.Color=blue
	glow.Range=14
	glow.Brightness=2
	glow.Parent=tip
	local rope=Instance.new("Beam")
	rope.Attachment0=muzzle
	rope.Attachment1=socket
	rope.FaceCamera=true
	rope.Width0=.12
	rope.Width1=.12
	rope.Color=ColorSequence.new(rgb(247,195,108))
	rope.Segments=24
	rope.Parent=tip
	local hook={Tip=tip,Rope=rope,Tool=tool}
	function hook.move(pos,dir)
		tip.CFrame=CFrame.lookAt(pos,pos+(if dir.Magnitude>.01 then dir.Unit else v(0,0,-1)))
		for side,barb in barbs do
			barb.CFrame=tip.CFrame*CFrame.new(side*.34,0,-.25)*CFrame.Angles(0,side*.63,0)
		end
	end
	function hook.destroy() tip:Destroy() end
	return hook
end
-- Крюк летит по дуге к точке над локацией и остаётся там. Возвращает крюк или nil при прерывании.
function Harpoon.launch(tool,hover)
	local start=tool.Handle.Muzzle.WorldPosition
	local hook=makeHook(tool,start)
	recoil(tool)
	sound(tool.Handle,"action_get_up.mp3",.42,1.5)
	local lift=math.max(12,(hover-start).Magnitude*.18)
	local last=start
	local ok=animate(cfg.Throw.Flight,function(t)
		if not holding(tool) then return false end
		local e=1-(1-t)^2
		local pos=start:Lerp(hover,e)+v(0,math.sin(e*math.pi)*lift,0)
		hook.move(pos,pos-last)
		last=pos
		hook.Rope.CurveSize0=-math.sin(t*math.pi)*lift*.2
	end)
	if not ok then hook.destroy() return nil end
	hook.Rope.CurveSize0=-6
	hook.Home=hover
	return hook
end
-- Крюк покачивается над локацией, пока done() не вернёт true. Возвращает false, если игрок потерял гарпун.
function Harpoon.hover(hook,done)
	local age=0
	while not done() do
		if not holding(hook.Tool) then return false end
		age+=RunService.Heartbeat:Wait()
		hook.move(hook.Home+v(0,math.sin(age*2.4)*.8,0),v(math.sin(age*.7),-1.6,math.cos(age*.7)))
	end
	return true
end
-- Крюк ныряет к выбранному яйцу и тянет его к игроку. Без яйца просто возвращается.
function Harpoon.retrieve(hook,egg)
	local tool=hook.Tool
	local muzzle=tool.Handle.Muzzle
	local ok=true
	if egg then
		local from=hook.Tip.Position
		local target=egg:GetPivot().Position
		ok=animate(.28,function(t)
			if not holding(tool) then return false end
			hook.move(from:Lerp(target,t*t),target-from)
		end)
		if ok then
			local shell=egg.PrimaryPart
			local highlight=Instance.new("Highlight")
			highlight.FillColor=blue
			highlight.OutlineColor=Color3.new(1,1,1)
			highlight.Parent=egg
			local sparks=Instance.new("Sparkles",shell)
			sparks.SparkleColor=if egg:GetAttribute("FireEgg") then rgb(255,149,48) else blue
			Debris:AddItem(sparks,.38)
			Tween:Create(highlight,TweenInfo.new(.5),{FillTransparency=1,OutlineTransparency=1}):Play()
			sound(shell,"impact_water.mp3",.48,1.75)
			hook.Rope.Width0=.22
			hook.Rope.Width1=.22
		end
	end
	if not ok then hook.destroy() return false end
	local reel=sound(tool.Handle,"action_falling.ogg",.16,2.2,true)
	local from=hook.Tip.Position
	local initial=egg and egg:GetPivot()
	local distance=(muzzle.WorldPosition-from).Magnitude
	local lift=math.max(6,distance*.12)
	ok=animate(math.clamp(distance/cfg.Throw.PullSpeed,.5,1.8),function(t)
		if not holding(tool) then return false end
		local progress=t*t*(3-2*t)
		local dest=muzzle.WorldPosition
		local pos=from:Lerp(dest,progress)+v(0,math.sin(progress*math.pi)*lift,0)
		hook.move(pos,dest-pos)
		hook.Rope.CurveSize0=math.sin(t*math.pi)*.38
		if egg then
			egg:PivotTo(CFrame.new(pos+(initial.Position-from)*(1-progress))*CFrame.Angles(.1*math.sin(9*t),2*t,.13*math.sin(t*12)))
		end
	end)
	reel:Destroy()
	hook.destroy()
	return ok
end
-- Выстрел в тире: короткая вспышка от дула к мишени и качание мишени.
function Harpoon.practice(tool,target)
	local muzzle=tool.Handle:FindFirstChild("Muzzle")
	if not muzzle then return end
	local start=muzzle.WorldPosition
	local bolt=models.part(workspace,"PracticeBolt",v(.25,.25,1.2),CFrame.lookAt(start,target.Position),blue)
	bolt.CanCollide=false
	bolt.CanQuery=false
	bolt.CanTouch=false
	bolt.Material=Enum.Material.Neon
	recoil(tool)
	sound(tool.Handle,"action_get_up.mp3",.18,2.2)
	local tween=Tween:Create(bolt,TweenInfo.new(.18,Enum.EasingStyle.Linear),{CFrame=CFrame.lookAt(target.Position,target.Position+(target.Position-start))})
	tween:Play()
	tween.Completed:Once(function()
		bolt:Destroy()
		-- Мишень и её кольца стоят в одной позиции: качаем все вместе.
		for _,part in {target,table.unpack(target:GetChildren())} do
			if part:IsA("BasePart") then
				bases[part]=bases[part] or part.CFrame
				part.CFrame=bases[part]*CFrame.Angles(0,0,math.rad(14))
				Tween:Create(part,TweenInfo.new(.35,Enum.EasingStyle.Elastic),{CFrame=bases[part]}):Play()
			end
		end
	end)
end
return Harpoon
