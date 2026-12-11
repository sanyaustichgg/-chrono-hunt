local shared = game.ReplicatedStorage.Chrono
local cfg = require(shared.Config)
local models = require(shared.Models)
local v, rgb = Vector3.new, Color3.fromRGB
local World = {}
local land = Instance.new("Folder")
land.Name = "Expedition"
land.Parent = workspace
local function block(name,size,pos,col,material)
	local p=models.part(land,name,size,CFrame.new(pos),col)
	p.Material=material or Enum.Material.SmoothPlastic
	return p
end
local function title(anchor,text,height)
	local gui=Instance.new("BillboardGui")
	gui.Size=UDim2.fromOffset(235,36)
	gui.StudsOffset=v(0,height,0)
	gui.MaxDistance=85
	gui.Parent=anchor
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1)
	label.BackgroundTransparency=1
	label.TextColor3=rgb(255,244,218)
	label.TextStrokeTransparency=.25
	label.Font=Enum.Font.GothamBold
	label.TextSize=15
	label.Text=text
	label.Parent=gui
end
local function tree(x,z,ice,i)
	local h=6+i%3
	block("Trunk",v(1.7,h,1.7),v(x,h/2,z),rgb(104,87,75),Enum.Material.Wood)
	for j=0,2 do
		local w=8-j*1.8
		local b=block("Canopy",v(w,2.4,w),v(x,h+j*1.55,z),if ice then rgb(184+j*17,219+j*9,232+j*7) else rgb(50+j*8,119+j*13,88+j*6))
		b.Orientation=v(0,i*21+j*15,0)
	end
end
function World.build()
	local light=game:GetService("Lighting")
	light.ClockTime=10.4
	light.Brightness=2.7
	light.Ambient=rgb(125,135,128)
	light.OutdoorAmbient=rgb(152,165,161)
	block("Camp",v(132,3,44),v(0,-1.5,26),rgb(185,165,121),Enum.Material.Sand)
	local spawn=Instance.new("SpawnLocation")
	spawn.Anchored=true
	spawn.Size=v(10,.5,8)
	spawn.Position=v(0,.25,9)
	spawn.Neutral=true
	spawn.Duration=0
	spawn.Color=rgb(103,147,128)
	spawn.Parent=land
	for i,zone in cfg.Biomes do
		local ice=i==2
		block(zone.Id,v(132,3,92),v(0,-1.5,zone.Z),if ice then rgb(213,231,236) else rgb(106,161,96),if ice then Enum.Material.Snow else Enum.Material.Grass)
		block("Trail",v(8,.15,92),v(0,.065,zone.Z),if ice then rgb(152,198,215) else rgb(197,175,125))
		for j=1,7 do
			for _,side in {-1,1} do
				tree(side*(47+j%3*5),zone.Z-44+j*11,ice,j)
				local rock=block("Outcrop",v(4+j%3,3+j%2,5),v(side*(31+j%3*3),1,zone.Z-47+j*12),if ice then rgb(130,192,215) else rgb(99,123,105))
				rock.Orientation=v(0,23*j,13)
				local x=side*(27+j%2*4)
				local z=zone.Z-47+j*12
				for k=1,3 do
					local prop=block(if ice then "GlacierShard" else "Fern",
						if ice then v(1.45,3+k,1.3) else v(1.2,.48,4.2),
						v(x+k*.7,if ice then 1.7 else .95,z+k*.4),
						if ice then rgb(125+k*14,208+k*6,232) else rgb(61+k*8,143+k*9,88))
					prop.Orientation=v(if ice then k*9 else -23,k*49,if ice then -12 else 0)
				end
			end
		end
		local post=block("Waypost",v(3,5,1.2),v(-6,2.5,zone.Z+42),if ice then rgb(91,138,169) else rgb(95,124,80))
		title(post,zone.Name,3.8)
	end
	local gate=block("IcePass",v(2.4,4,2.4),v(5,2,-82),rgb(97,203,219),Enum.Material.Neon)
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText="Открыть • "..cfg.IcePrice.." мон."
	prompt.ObjectText="Ледниковый предел"
	prompt.HoldDuration=.2
	prompt.MaxActivationDistance=14
	prompt.Parent=gate
	World.gate=gate
	return prompt
end
function World.egg(zone,pos,fire)
	local egg=models.egg(land,CFrame.new(pos),if fire then rgb(255,89,29) else zone.Shell)
	egg:SetAttribute("Biome",zone.Id)
	egg:SetAttribute("FireEgg",fire)
	if fire then
		models.flame(egg.PrimaryPart,5)
		title(egg.PrimaryPart,"Огненное яйцо",3.9)
	end
	return egg
end
local plots={}
function World.plot(player)
	local index=1
	while plots[index] do index+=1 end
	local x=((index-1)%4-1.5)*29
	local z=27+math.floor((index-1)/4)*20
	local plot=Instance.new("Model")
	plot.Name="Pen_"..player.UserId
	plot.Parent=land
	local function board(name,size,pos,col)
		return models.part(plot,name,size,CFrame.new(v(x,0,z)+pos),col)
	end
	local floor=board("Pasture",v(26,1,16),v(0,.1,0),rgb(134,164,106))
	local wood=rgb(133,99,69)
	board("Rail",v(26,1,1),v(0,2.1,8),wood)
	for _,s in {-1,1} do
		board("Rail",v(1,1,16),v(13*s,2.1,0),wood)
		board("Post",v(1.3,3.5,1.3),v(13*s,1.75,8),wood)
	end
	title(floor,player.DisplayName.." • загон",4.8)
	local slots={}
	for i=1,cfg.Pens do
		local pad=board("Pad"..i,v(5,.25,5),v((i-(cfg.Pens+1)/2)*7,.72,0),rgb(180,188,140))
		slots[i]=pad
	end
	local base={Index=index,Model=plot,Slots=slots}
	plots[index]=base
	return base
end
function World.clear(base)
	plots[base.Index]=nil
	base.Model:Destroy()
end
function World.display(base,slot,item)
	local pad=base.Slots[slot]
	local old=pad:FindFirstChildOfClass("Model")
	if old then old:Destroy() end
	if item then
		local pet=models.pet(cfg.Species[item.Species],item.Gold)
		pet:ScaleTo(item.Scale)
		pet:PivotTo(pad.CFrame*CFrame.new(0,.15+1.7*item.Scale,0))
		pet.Parent=pad
		title(pet.PrimaryPart,cfg.Species[item.Species].Name.."  +"..item.Income.."/с",2.4)
	end
end
return World
