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
	return gui
end
-- Оформление локаций: земля, тропа, крона, скала и мелкий декор.
local styles={
	Jungle={Ground=rgb(106,161,96),Mat=Enum.Material.Grass,Trail=rgb(197,175,125),Trunk=rgb(104,87,75),
		Canopy=function(j) return rgb(50+j*8,119+j*13,88+j*6) end,Rock=rgb(99,123,105),Prop="Fern",Post=rgb(95,124,80)},
	Ice={Ground=rgb(213,231,236),Mat=Enum.Material.Snow,Trail=rgb(152,198,215),Trunk=rgb(104,87,75),
		Canopy=function(j) return rgb(184+j*17,219+j*9,232+j*7) end,Rock=rgb(130,192,215),Prop="GlacierShard",Post=rgb(91,138,169)},
	Volcano={Ground=rgb(58,52,52),Mat=Enum.Material.Basalt,Trail=rgb(112,70,52),Trunk=rgb(42,36,36),
		Canopy=function(j) return rgb(70+j*10,60+j*6,58+j*4) end,Rock=rgb(48,44,48),Prop="LavaCrack",Post=rgb(120,62,40)},
	Sky={Ground=rgb(196,232,190),Mat=Enum.Material.Grass,Trail=rgb(246,240,255),Trunk=rgb(222,214,236),
		Canopy=function(j) return rgb(246,240-j*8,255) end,Rock=rgb(178,196,232),Prop="Cloud",Post=rgb(150,140,220)},
}
local function tree(x,z,style,i)
	local h=6+i%3
	block("Trunk",v(1.7,h,1.7),v(x,h/2,z),style.Trunk,Enum.Material.Wood)
	for j=0,2 do
		local w=8-j*1.8
		local b=block("Canopy",v(w,2.4,w),v(x,h+j*1.55,z),style.Canopy(j))
		b.Orientation=v(0,i*21+j*15,0)
	end
end
local function prop(style,x,z,k)
	local kind=style.Prop
	if kind=="GlacierShard" then
		local p=block(kind,v(1.45,3+k,1.3),v(x+k*.7,1.7,z+k*.4),rgb(125+k*14,208+k*6,232))
		p.Orientation=v(k*9,k*49,-12)
	elseif kind=="LavaCrack" then
		local p=block(kind,v(1,.2,4.5),v(x+k*.9,.05,z+k*.5),rgb(255,110+k*25,30),Enum.Material.Neon)
		p.Orientation=v(0,k*49,0)
	elseif kind=="Cloud" then
		local p=models.part(land,kind,v(3+k,2+k*.4,3+k),CFrame.new(x+k*.9,1.2+k*.3,z+k*.6),rgb(255,255,255),Enum.PartType.Ball)
		p.Material=Enum.Material.SmoothPlastic
		p.Transparency=.15
	else
		local p=block(kind,v(1.2,.48,4.2),v(x+k*.7,.95,z+k*.4),rgb(61+k*8,143+k*9,88))
		p.Orientation=v(-23,k*49,0)
	end
end
-- Особые детали: вулканы и лавовые реки, парящие острова и облака под краем.
local function landmarks(zone,depth)
	if zone.Id=="Volcano" then
		for _,side in {-1,1} do
			local cone=models.part(land,"Volcano",v(18,34,34),CFrame.new(side*58,10,zone.Z-10)*CFrame.Angles(0,0,math.rad(90)),rgb(72,56,52),Enum.PartType.Cylinder)
			cone.Material=Enum.Material.Basalt
			local crater=block("Crater",v(10,1,10),v(side*58,19.6,zone.Z-10),rgb(255,96,24),Enum.Material.Neon)
			models.flame(crater,9)
			block("LavaRiver",v(5,.2,depth),v(side*38,.08,zone.Z),rgb(255,120,30),Enum.Material.Neon)
		end
	elseif zone.Id=="Sky" then
		for i=1,6 do
			local side=if i%2==0 then 1 else -1
			local island=block("FloatingIsland",v(12+i%3*4,3,10+i%2*4),v(side*(40+i*3),14+i*3,zone.Z-38+i*13),rgb(132,196,120),Enum.Material.Grass)
			block("IslandRock",v(9+i%3*3,4,8),v(island.Position.X,island.Position.Y-3.4,island.Position.Z),rgb(176,168,196),Enum.Material.Rock)
		end
		for x=-60,60,20 do
			for _,dz in {-depth/2,depth/2} do
				local cloud=models.part(land,"EdgeCloud",v(16,6,10),CFrame.new(x,-3,zone.Z+dz),rgb(255,255,255),Enum.PartType.Ball)
				cloud.Transparency=.2
			end
		end
	end
end
-- Зелёная зона броска у края первого биома: рамка, полупрозрачный пол и подпись.
local function throwZone()
	local z=cfg.ThrowZone
	local green=rgb(70,235,90)
	local floor=block("ThrowZone",v(z.Width,.1,z.Depth),v(z.X,.06,z.Z),green,Enum.Material.Neon)
	floor.Transparency=.75
	floor.CanQuery=false
	for _,s in {-1,1} do
		block("ThrowZoneFrame",v(z.Width+1,.35,1),v(z.X,.2,z.Z+s*z.Depth/2),green,Enum.Material.Neon).CanQuery=false
		block("ThrowZoneFrame",v(1,.35,z.Depth+1),v(z.X+s*z.Width/2,.2,z.Z),green,Enum.Material.Neon).CanQuery=false
	end
	local post=block("ThrowZoneSign",v(1,1,1),v(z.X+z.Width/2-3,.5,z.Z+z.Depth/2),green,Enum.Material.Neon)
	post.Transparency=1
	post.CanQuery=false
	title(post,"Зона броска",3).MaxDistance=200
end
function World.build()
	local light=game:GetService("Lighting")
	light.ClockTime=10.4
	light.Brightness=2.7
	light.Ambient=rgb(125,135,128)
	light.OutdoorAmbient=rgb(152,165,161)
	block("Camp",v(132,3,84),v(0,-1.5,46),rgb(185,165,121),Enum.Material.Sand)
	-- Невидимый барьер: игрок остаётся в лагере, в локации летит только крюк.
	local barrier=block("CampBarrier",v(132,60,2),v(0,30,cfg.Throw.OriginZ-1),rgb(255,255,255))
	barrier.Transparency=1
	barrier.CanQuery=false
	local edge=block("ThrowLine",v(132,.12,.8),v(0,.07,cfg.Throw.OriginZ+.6),rgb(72,231,213),Enum.Material.Neon)
	edge.CanQuery=false
	local spawn=Instance.new("SpawnLocation")
	spawn.Anchored=true
	spawn.Size=v(10,.5,8)
	spawn.Position=v(0,.25,9)
	spawn.Neutral=true
	spawn.Duration=0
	spawn.Color=rgb(103,147,128)
	spawn.Parent=land
	local depth=cfg.BiomeDepth
	for i,zone in cfg.Biomes do
		local style=styles[zone.Id]
		block(zone.Id,v(132,3,depth),v(0,-1.5,zone.Z),style.Ground,style.Mat)
		block("Trail",v(8,.15,depth),v(0,.065,zone.Z),style.Trail)
		for j=1,7 do
			for _,side in {-1,1} do
				tree(side*(47+j%3*5),zone.Z-44+j*11,style,j)
				local rock=block("Outcrop",v(4+j%3,3+j%2,5),v(side*(31+j%3*3),1,zone.Z-47+j*12),style.Rock)
				rock.Orientation=v(0,23*j,13)
				local x=side*(27+j%2*4)
				local z=zone.Z-47+j*12
				for k=1,3 do prop(style,x,z,k) end
			end
		end
		landmarks(zone,depth)
		local post=block("Waypost",v(3,5,1.2),v(-6,2.5,zone.Z+42),style.Post)
		title(post,zone.Name.." • сила "..cfg.need(i),3.8).MaxDistance=400
	end
	throwZone()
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
	local z=27+math.floor((index-1)/4)*34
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
	-- Личный тир за загоном: коврик, мишень и табличка с уровнем.
	local mat=board("TrainingMat",v(10,.3,6),v(0,.15,13),rgb(72,231,213))
	mat.Material=Enum.Material.Neon
	mat.Transparency=.35
	board("TargetStand",v(.6,4,.6),v(0,2,21),wood)
	local target=models.part(plot,"Target",v(.5,4.6,4.6),CFrame.new(x,5.4,z+21)*CFrame.Angles(0,math.rad(90),0),rgb(245,239,216),Enum.PartType.Cylinder)
	for r,col in {rgb(220,70,60),rgb(245,239,216),rgb(220,70,60)} do
		local ring=models.part(target,"Ring",v(.55,4.6-r*1.2,4.6-r*1.2),target.CFrame,col,Enum.PartType.Cylinder)
		ring.CanQuery=false
	end
	local sign=title(target,"",4.2)
	sign.Size=UDim2.fromOffset(260,52)
	sign.MaxDistance=120
	local base={Index=index,Model=plot,Slots=slots,Mat=mat,Target=target,Sign=sign.TextLabel,Owner=player}
	plots[index]=base
	return base
end
-- Табличка личного тира: уровень, прирост и цена улучшения.
function World.tir(base,level)
	local next=if level<cfg.Training.MaxLevel then ("\nУлучшить: %d мон."):format(cfg.trainCost(level)) else "\nМаксимум"
	base.Sign.Text=("Тир %s • ур. %d • +%d силы/с"):format(base.Owner.DisplayName,level,cfg.trainGain(level))..next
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
