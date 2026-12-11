local http=game:GetService("HttpService")
local cfg=require(game.ReplicatedStorage.Chrono.Config)
local World=require(script.Parent.World)
local Inventory={}
local profiles={}
local online={}
local function show(folder,item)
	local entry=Instance.new("StringValue")
	entry.Name=item.Id
	entry.Value=item.Species
	for _,key in {"Income","Size","Gold","Slot","Scale"} do entry:SetAttribute(key,item[key]) end
	entry.Parent=folder
	return entry
end
function Inventory.attach(player)
	local p=profiles[player.UserId] or {Items={},Cash=0,Rate=0,Ice=false}
	profiles[player.UserId]=p
	local base=World.plot(player)
	online[player]={Profile=p,Base=base}
	local folder=Instance.new("Folder")
	folder.Name="Collection"
	for _,item in p.Items do
		show(folder,item)
		if item.Slot>0 then World.display(base,item.Slot,item) end
	end
	player:SetAttribute("Cash",p.Cash)
	player:SetAttribute("Rate",p.Rate)
	player:SetAttribute("Ice",p.Ice)
	folder.Parent=player
end
function Inventory.detach(player)
	local s=online[player]
	if s then World.clear(s.Base) online[player]=nil end
end
function Inventory.grant(userId,item)
	local p=profiles[userId]
	if item.Id or not p then return end
	item.Id=http:GenerateGUID(false)
	p.Items[item.Id]=item
	local player=game.Players:GetPlayerByUserId(userId)
	if player and online[player] then show(player.Collection,item) end
end
function Inventory.place(player,id,placed)
	local s=online[player]
	if not s or typeof(id)~="string" or #id~=36 or typeof(placed)~="boolean" then return end
	local p=s.Profile
	local item=p.Items[id]
	if not item or (item.Slot>0)==placed then return end
	local slot=item.Slot
	if placed then
		local occupied={}
		for _,owned in p.Items do if owned.Slot>0 then occupied[owned.Slot]=true end end
		for i=1,cfg.Pens do if not occupied[i] then slot=i break end end
		if slot==0 then return "Загон заполнен. Верните одного зверя." end
	end
	item.Slot=if placed then slot else 0
	p.Rate+=if placed then item.Income else -item.Income
	player:SetAttribute("Rate",p.Rate)
	player.Collection[id]:SetAttribute("Slot",item.Slot)
	World.display(s.Base,slot,if placed then item else nil)
end
function Inventory.buyIce(player)
	local s=online[player]
	if not s or s.Profile.Ice then return end
	local p=s.Profile
	if p.Cash<cfg.IcePrice then return "Для пропуска нужно "..cfg.IcePrice.." мон." end
	p.Cash-=cfg.IcePrice
	p.Ice=true
	player:SetAttribute("Cash",p.Cash)
	player:SetAttribute("Ice",true)
	return "Ледниковый предел открыт"
end
function Inventory.tick()
	for player,s in online do
		local p=s.Profile
		if p.Rate>0 then p.Cash+=p.Rate player:SetAttribute("Cash",p.Cash) end
	end
end
return Inventory