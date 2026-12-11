local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.Chrono
local cfg=require(shared.Config)
local World=require(script.Parent.World)
local Inventory=require(script.Parent.Inventory)
local Harpoon=require(script.Parent.Harpoon)
local Loot=require(script.Parent.Loot)
local function remote(name)
	local event=Instance.new("RemoteEvent")
	event.Name=name
	event.Parent=shared
	return event
end
local shot=remote("Shoot")
local feedback=remote("Feedback")
local placement=remote("Placement")
local finish=remote("FinishHatch")
local flightEvent=remote("GuidedFlight")
local steer=remote("Steer")
local gate=World.build()
local eggs={}
local busy={}
local pending={}
local lastPlacement={}
local rng=Random.new()
local flights={}
local function spawnEgg(zone,previous)
	local positions={}
	for x=-24,24,8 do
		if math.abs(x)>=8 then
			for z=-35,35,7 do
				local pos=Vector3.new(x,2.1,zone.Z+z)
				local open=pos~=previous
				for _,slot in eggs do
					if (slot.Position-pos).Magnitude<5 then open=false break end
				end
				if open then table.insert(positions,pos) end
			end
		end
	end
	local pos=positions[rng:NextInteger(1,#positions)]
	local fire=rng:NextNumber()<cfg.Eggs.FireChance
	local egg=World.egg(zone,pos,fire)
	eggs[egg]={Zone=zone,Position=pos,Fire=fire}
end
for _,zone in cfg.Biomes do
	for _=1,cfg.Eggs.Count do spawnEgg(zone) end
end
local function attach(player)
	if player:FindFirstChild("Collection") then return end
	Inventory.attach(player)
	player.CharacterAdded:Connect(Harpoon.equip)
	player.CharacterAppearanceLoaded:Connect(Harpoon.equip)
	if player.Character then task.spawn(Harpoon.equip,player.Character) end
end
Players.PlayerAdded:Connect(attach)
for _,player in Players:GetPlayers() do attach(player) end

local function award(player,item)
	if pending[player]~=item then return end
	pending[player]=nil
	Inventory.grant(player.UserId,item)
end
finish.OnServerEvent:Connect(function(player)
	local item=pending[player]
	if item then award(player,item) end
end)
Players.PlayerRemoving:Connect(function(player)
	if pending[player] then award(player,pending[player]) end
	Inventory.detach(player)
	busy[player]=nil
	lastPlacement[player]=nil
end)
placement.OnServerEvent:Connect(function(player,id,placed)
	if time()-(lastPlacement[player] or -1)<.12 then return end
	lastPlacement[player]=time()
	local msg=Inventory.place(player,id,placed)
	if msg then feedback:FireClient(player,"hint",msg) end
end)
gate.Triggered:Connect(function(player)
	local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position-World.gate.Position).Magnitude>16 then return end
	local msg=Inventory.buyIce(player)
	if msg then feedback:FireClient(player,"hint",msg) end
end)

steer.OnServerEvent:Connect(function(player,input)
	local state=flights[player]
	if not state or typeof(input)~="Vector2" or not(input.Magnitude<=1.01) then return end
	local now=time()
	if now-state.Last<cfg.Guided.InputInterval*.72 then return end
	state.Last=now
	state.Input=input
end)

local function reserve(player,hit)
	local egg=hit and hit.Instance.Parent
	local slot=eggs[egg]
	if slot and slot.Zone.Id=="Ice" and not player:GetAttribute("Ice") then
		feedback:FireClient(player,"hint","Пропуск в ледник продаётся у границы")
		return nil,nil
	end
	if slot then
		eggs[egg]=nil
		return egg,slot
	end
	return nil,nil
end

local function deliver(player,tool,endpoint,egg,slot,guided)
	local ok=Harpoon.cast(tool,endpoint,egg,guided)
	if not slot then return end
	egg:Destroy()
	task.delay(cfg.Respawn,spawnEgg,slot.Zone,slot.Position)
	if ok and player.Parent==Players then
		local item=Loot.roll(slot.Zone.Id,slot.Fire)
		item.FireEgg=slot.Fire
		pending[player]=item
		feedback:FireClient(player,"hatch",item)
		task.delay(cfg.Hatch,function() award(player,item) end)
	end
end

shot.OnServerEvent:Connect(function(player,point)
	if typeof(point)~="Vector3" or not(point.Magnitude<1e6) or busy[player] or pending[player] then return end
	local char=player.Character
	local head=char and char:FindFirstChild("Head")
	local tool=char and char:FindFirstChild("Гарпун")
	local human=char and char:FindFirstChildOfClass("Humanoid")
	if not head or not human or human.Health<=0 or not tool or not tool:FindFirstChild("Handle") then return end
	local delta=point-head.Position
	if delta.Magnitude<.01 then return end
	busy[player]=true
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={char}
	if cfg.CaptureMode=="Guided" then
		local hit=Harpoon.guide(player,tool,human,head.Position,delta.Unit,params,flightEvent,flights)
		local egg,slot=reserve(player,hit)
		flightEvent:FireClient(player,"end",slot~=nil)
		if slot then deliver(player,tool,hit.Position,egg,slot,true) end
		task.wait(cfg.Reload)
		busy[player]=nil
		return
	end
	local direction=delta.Unit*math.min(cfg.Range,delta.Magnitude+.6)
	local hit=workspace:Raycast(head.Position,direction,params)
	local egg,slot=reserve(player,hit)
	local endpoint=if hit then hit.Position else head.Position+direction
	deliver(player,tool,endpoint,egg,slot,false)
	task.wait(cfg.Reload)
	busy[player]=nil
end)
task.spawn(function()
	while task.wait(1) do
		Inventory.tick()
		for _,p in Players:GetPlayers() do
			local ch=p.Character
			local root=ch and ch:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Z < -89 and not p:GetAttribute("Ice") then
				ch:PivotTo(CFrame.new(4,4,-78))
				feedback:FireClient(p,"hint","Откройте проход у голубого столба • "..cfg.IcePrice.." мон.")
			end
		end
	end
end)
