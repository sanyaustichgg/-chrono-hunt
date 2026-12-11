local RunService=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local shared=game.ReplicatedStorage.Chrono
local cfg=require(shared.Config)
local models=require(shared.Models)
local v,rgb=Vector3.new,Color3.fromRGB
local Harpoon={}
local blue=rgb(72,231,213)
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
function Harpoon.cast(tool,endpoint,egg,alreadyArrived)
	local handle=tool.Handle
	local muzzle=handle.Muzzle
	local start=muzzle.WorldPosition
	local tip=models.part(workspace,"Hook",v(.34,.34,1.35),CFrame.new(start),blue)
	tip.CanCollide=false
	tip.CanQuery=false
	tip.Material=Enum.Material.Neon
	local socket=Instance.new("Attachment",tip)
	local tail=Instance.new("Attachment",tip)
	tail.Position=v(0,0,.62)
	local trail=Instance.new("Trail")
	trail.Attachment0=socket
	trail.Attachment1=tail
	trail.Lifetime=.13
	trail.FaceCamera=true
	trail.Color=ColorSequence.new(blue)
	trail.Transparency=NumberSequence.new(.2,1)
	trail.Parent=tip
	local barbs={}
	for _,side in {-1,1} do
		local barb=models.part(tip,"Barb",v(.15,.16,.72),CFrame.new(start),blue)
		barb.CanCollide=false
		barb.CanQuery=false
		barb.Material=Enum.Material.Neon
		barbs[side]=barb
	end
	local rope=Instance.new("Beam")
	rope.Attachment0=muzzle
	rope.Attachment1=socket
	rope.FaceCamera=true
	rope.Width0=.105
	rope.Width1=.09
	rope.Color=ColorSequence.new(rgb(247,195,108))
	rope.CurveSize0=1
	rope.Parent=tip
	local rest=CFrame.new(0,-.18,.24)
	tool.Grip=rest*CFrame.new(0,0,.32)*CFrame.Angles(math.rad(-12),0,0)
	Tween:Create(tool,TweenInfo.new(.18),{Grip=rest}):Play()
	sound(handle,"action_get_up.mp3",.38,1.7)
	local function alive()
		local human=tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid")
		return handle.Parent and human and human.Health>0
	end
	local function move(pos,dir)
		tip.CFrame=CFrame.lookAt(pos,pos+(if dir.Magnitude>.01 then dir.Unit else v(0,0,-1)))
		for side,barb in barbs do
			barb.CFrame=tip.CFrame*CFrame.new(side*.18,0,-.12)*CFrame.Angles(0,side*.63,0)
		end
	end
	local ok=alreadyArrived or animate(cfg.Flight,function(t)
		if not alive() then return false end
		move(start:Lerp(endpoint,t),endpoint-start)
	end)
	if ok and egg then
		move(endpoint,endpoint-start)
		local shell=egg.PrimaryPart
		local highlight=Instance.new("Highlight")
		highlight.FillColor=blue
		highlight.OutlineColor=Color3.new(1,1,1)
		highlight.Parent=egg
		local sparks=Instance.new("Sparkles",shell)
		sparks.SparkleColor=if egg:GetAttribute("FireEgg") then Color3.fromRGB(255,149,48) else blue
		Debris:AddItem(sparks,.38)
		Tween:Create(highlight,TweenInfo.new(.35),{FillTransparency=1,OutlineTransparency=1}):Play()
		sound(shell,"impact_water.mp3",.48,1.75)
		rope.Width0=.21
		rope.CurveSize0=0
	end
	local initial=egg and egg:GetPivot()
	local reel
	if ok then
		reel=sound(handle,"action_falling.ogg",.16,2.2,true)
		ok=animate(if egg then cfg.Pull else cfg.Flight,function(t)
			if not alive() then return false end
			local progress=t*t*(3-2*t)
			local dest=muzzle.WorldPosition
			local pos=endpoint:Lerp(dest,progress)
			move(pos,dest-endpoint)
			rope.CurveSize0=math.sin(t*math.pi)*.38
			if egg then
				egg:PivotTo(CFrame.new(initial.Position:Lerp(dest,progress)+v(0,math.sin(t*math.pi)*1.25,0))*CFrame.Angles(.1*math.sin(9*t),2*t,.13*math.sin(t*12)))
				move(egg.PrimaryPart.Position,dest-endpoint)
			end
		end)
	end
	if reel then reel:Destroy() end
	tip:Destroy()
	return ok
end
function Harpoon.guide(player,tool,human,pos,direction,params,event,flights)
	local settings=cfg.Guided
	local tip=models.part(workspace,"GuidedHook",v(.55,.55,2),CFrame.lookAt(pos,pos+direction),blue)
	tip.CanCollide=false
	tip.CanQuery=false
	tip.CanTouch=false
	tip.Material=Enum.Material.Neon
	local top=Instance.new("Attachment",tip)
	local bottom=Instance.new("Attachment",tip)
	top.Position=v(0,.27,.68)
	bottom.Position=v(0,-.27,.68)
	local trail=Instance.new("Trail")
	trail.Attachment0=top
	trail.Attachment1=bottom
	trail.FaceCamera=true
	trail.Lifetime=.3
	trail.Color=ColorSequence.new(blue)
	trail.Transparency=NumberSequence.new(.08,1)
	trail.Parent=tip
	local state={Input=Vector2.zero,Last=-math.huge}
	flights[player]=state
	event:FireClient(player,"start",tip)
	sound(tool.Handle,"action_get_up.mp3",.38,1.7)
	local age=0
	local hit
	while age<settings.Duration and not hit and player.Parent and tool.Parent==human.Parent and human.Health>0 do
		local dt=math.min(RunService.Heartbeat:Wait(),settings.Duration-age)
		age+=dt
		local input=if time()-state.Last<.25 then state.Input else Vector2.zero
		local turn=input*settings.TurnRate*dt
		local yaw=CFrame.fromAxisAngle(Vector3.yAxis,-turn.X):VectorToWorldSpace(direction)
		local right=yaw:Cross(Vector3.yAxis)
		if right.Magnitude>.01 then
			local pitched=CFrame.fromAxisAngle(right.Unit,-turn.Y):VectorToWorldSpace(yaw)
			if math.abs(pitched.Y)<.95 or math.abs(pitched.Y)<math.abs(yaw.Y) then yaw=pitched end
		end
		direction=yaw
		local step=direction*settings.Speed*dt
		if step.Magnitude>0 then hit=workspace:Raycast(pos,step,params) end
		pos=if hit then hit.Position else pos+step
		tip.CFrame=CFrame.lookAt(pos,pos+direction)
	end
	flights[player]=nil
	task.delay(.38,function() tip:Destroy() end)
	return hit
end
return Harpoon
