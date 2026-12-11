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
local feedback=remote("Feedback")
local placement=remote("Placement")
local finish=remote("FinishHatch")
local throwEvent=remote("Throw")
local pickEvent=remote("Pick")
local view=remote("HookView")
local aimEvent=remote("Aim")
local upgradeEvent=remote("UpgradeTir")
World.build()
local eggs={}
local busy={}
local pending={}
local lastPlacement={}
local hovering={}
local aiming={}
local lastUpgrade={}
local rng=Random.new()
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
	hovering[player]=nil
	aiming[player]=nil
	lastUpgrade[player]=nil
	lastPlacement[player]=nil
end)
placement.OnServerEvent:Connect(function(player,id,placed)
	if time()-(lastPlacement[player] or -1)<.12 then return end
	lastPlacement[player]=time()
	local msg=Inventory.place(player,id,placed)
	if msg then feedback:FireClient(player,"hint",msg) end
end)

-- Выбор яйца, пока крюк висит над локацией. Яйцо достаётся первому подтверждённому выбору.
pickEvent.OnServerEvent:Connect(function(player,egg)
	local state=hovering[player]
	if not state or state.Egg or typeof(egg)~="Instance" then return end
	local slot=eggs[egg]
	if not slot then
		if egg.Name=="Egg" then feedback:FireClient(player,"hint","Это яйцо уже забрали") end
		return
	end
	if slot.Zone~=state.Zone then return end
	eggs[egg]=nil
	state.Egg=egg
	state.Slot=slot
end)

local function deliver(player,egg,slot,ok,boost)
	egg:Destroy()
	task.delay(cfg.Respawn,spawnEgg,slot.Zone,slot.Position)
	if ok and player.Parent==Players then
		local item=Loot.roll(slot.Zone.Id,slot.Fire,boost)
		item.FireEgg=slot.Fire
		pending[player]=item
		feedback:FireClient(player,"hatch",item)
		task.delay(cfg.Hatch,function() award(player,item) end)
	end
end

local function inZone(player)
	local char=player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local z=cfg.ThrowZone
	return math.abs(root.Position.X-z.X)<=z.Width/2+1 and math.abs(root.Position.Z-z.Z)<=z.Depth/2+1
end
local function armed(player)
	local char=player.Character
	local tool=char and char:FindFirstChild("Гарпун")
	local human=char and char:FindFirstChildOfClass("Humanoid")
	if not human or human.Health<=0 or not tool or not tool:FindFirstChild("Handle") then return nil end
	return tool
end
-- Старт скиллчека: сервер выбирает центр зелёной зоны и засекает время.
aimEvent.OnServerEvent:Connect(function(player)
	if busy[player] or pending[player] or not armed(player) then view:FireClient(player,"cancel") return end
	if not inZone(player) then
		view:FireClient(player,"cancel")
		feedback:FireClient(player,"hint","Встаньте в зелёную зону броска")
		return
	end
	local s=cfg.Skill
	local margin=s.Red+s.Green/2+.03
	local center=margin+rng:NextNumber()*(1-2*margin)
	aiming[player]={Start=time(),Center=center}
	view:FireClient(player,"aim",center)
end)
-- Позиция, которую клиент мог видеть: ищем её в окне задержки, иначе берём серверную.
local function verified(claimed,elapsed)
	local s=cfg.Skill
	elapsed=math.min(elapsed,s.Timeout+s.Tolerance)
	local fallback=cfg.pointer(math.min(elapsed-.08,s.Timeout))
	if typeof(claimed)~="number" or claimed~=claimed then return fallback end
	for t=math.max(0,elapsed-s.Tolerance),math.min(elapsed,s.Timeout+.05),.01 do
		if math.abs(cfg.pointer(t)-claimed)<=.025 then return math.clamp(claimed,0,1) end
	end
	return fallback
end
throwEvent.OnServerEvent:Connect(function(player,claimed)
	local aim=aiming[player]
	aiming[player]=nil
	if not aim or busy[player] or pending[player] or not inZone(player) then return end
	local tool=armed(player)
	if not tool then return end
	busy[player]=true
	local pos=verified(claimed,time()-aim.Start)
	local grade=cfg.grade(pos,aim.Center)
	local distance=cfg.range(Inventory.strength(player))*grade.Distance
	local zone=cfg.landing(distance)
	local hover=Vector3.new(0,cfg.Throw.Height,zone.Z)
	view:FireClient(player,"grade",pos,grade.Name,grade.Distance)
	local hook=Harpoon.launch(tool,hover)
	if hook then
		local state={Zone=zone}
		hovering[player]=state
		view:FireClient(player,"hover",zone.Id,hover,cfg.Throw.Hover)
		local deadline=time()+cfg.Throw.Hover
		local held=Harpoon.hover(hook,function()
			return state.Egg~=nil or time()>=deadline or player.Parent~=Players
		end)
		hovering[player]=nil
		view:FireClient(player,"end",state.Egg~=nil)
		local ok=false
		if held then ok=Harpoon.retrieve(hook,state.Egg) else hook.destroy() end
		if state.Egg then deliver(player,state.Egg,state.Slot,ok,grade.Luck) end
		if held and not state.Egg and player.Parent==Players then
			feedback:FireClient(player,"hint","Крюк вернулся пустым")
		end
	else
		view:FireClient(player,"end",false)
	end
	task.wait(cfg.Reload)
	busy[player]=nil
end)
upgradeEvent.OnServerEvent:Connect(function(player)
	if time()-(lastUpgrade[player] or -1)<.2 then return end
	lastUpgrade[player]=time()
	local msg=Inventory.upgradeTir(player)
	if msg then feedback:FireClient(player,"hint",msg) end
end)

-- Личный тир: стоя на своём коврике, игрок каждую секунду получает силу по уровню тира.
local function training(player)
	local char=player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local base=Inventory.base(player)
	if not root or not base then return end
	local offset=base.Mat.CFrame:PointToObjectSpace(root.Position)
	if math.abs(offset.X)<=base.Mat.Size.X/2+.5 and math.abs(offset.Z)<=base.Mat.Size.Z/2+.5 and offset.Y<7 then
		return base.Target
	end
end
task.spawn(function()
	while task.wait(1) do
		Inventory.tick()
		for _,p in Players:GetPlayers() do
			local target=training(p)
			if target then
				Inventory.train(p)
				local tool=p.Character:FindFirstChild("Гарпун")
				if tool and not busy[p] then Harpoon.practice(tool,target) end
			end
			local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Z<cfg.Throw.OriginZ-3 then
				p.Character:PivotTo(CFrame.new(0,4,9))
			end
		end
	end
end)
