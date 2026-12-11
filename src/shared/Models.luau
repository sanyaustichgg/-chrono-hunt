local Models = {}
local v = Vector3.new
local rgb = Color3.fromRGB
function Models.flame(part,scale)
	local flame=Instance.new("Fire")
	flame.Color=rgb(255,83,27)
	flame.SecondaryColor=rgb(255,218,101)
	flame.Size=scale
	flame.Heat=scale*1.6
	flame.Parent=part
	local glow=Instance.new("PointLight")
	glow.Color=flame.Color
	glow.Range=scale*3
	glow.Brightness=2
	glow.Parent=part
	local sparks=Instance.new("Sparkles")
	sparks.SparkleColor=rgb(255,154,58)
	sparks.Parent=part
end
function Models.part(parent,name,size,cf,color,shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
function Models.pet(spec,gold)
	local m = Instance.new("Model")
	m.Name = spec.Id
	local skin = if gold then rgb(255,194,61) else spec.Color
	local cream = if gold then rgb(255,231,141) else skin:Lerp(rgb(255,246,217),0.58)
	local function limb(name,size,pos,col,angle,ball)
		local p = Models.part(m,name,size,CFrame.new(pos)*CFrame.Angles(0,0,math.rad(angle or 0)),col or skin,if ball then Enum.PartType.Ball else nil)
		p.CanCollide = false
		p.CanQuery = false
		return p
	end
	local kind = spec.Model
	m.PrimaryPart = limb("Body",v(2.4,1.7,3),v(0,1.7,0),skin,0,true)
	local height = if kind=="neck" then 3.8 else 2.45
	if kind=="neck" then limb("Neck",v(.9,2.1,1),v(0,2.8,-1.3)) end
	limb("Head",v(1.7,1.35,1.65),v(0,height,-1.65),skin,0,true)
	for _,s in {-1,1} do
		limb("Eye",v(.21,.32,.28),v(.78*s,height+.1,-2),rgb(29,43,48),0,true)
		for _,z in {-1,1} do limb("Paw",v(.7,1,.8),v(.77*s,.63,z*.91),cream) end
		if kind=="wing" then limb("Wing",v(3,.3,1.6),v(1.8*s,2.05,0),cream,15*s)
		elseif kind=="ears" or kind=="fox" then limb("Ear",v(.45,if kind=="ears" then 1.5 else .7,.5),v(.52*s,height+.85,-1.45),cream,10*s)
		elseif kind=="trunk" or kind=="fang" or kind=="horn" then
			limb("Ivory",v(.29,.92,.35),v(.55*s,height+(if kind=="horn" then .65 else -.52),-2.27),rgb(255,235,195),9*s)
		elseif kind=="antlers" then
			limb("Antler",v(.24,1.55,.28),v(.7*s,height+1,-1.4),cream,-24*s)
			limb("Tine",v(.63,.23,.27),v(.9*s,height+1,-1.4),cream)
		end
	end
	if kind=="trunk" then limb("Trunk",v(.62,1.45,.65),v(0,1.87,-2.52)) end
	if kind=="sail" or kind=="crest" then
		for i=1,3 do limb("Plate",v(.35,if kind=="sail" then 1.4 else .75,.58),v(0,2.56,i*.63-1.35),cream) end
	end
	limb("Tail",v(.72,.72,if kind=="fox" then 2.1 else 1.4),v(0,1.58,1.57),cream,0,true)
	if kind=="ember" then
		for i=1,5 do
			local spike=limb("LavaSpine",v(.38,1.22-i*.08,.44),v(0,2.52-i*.08,i*.48-1.42),rgb(255,126+i*14,28),12)
			spike.Material=Enum.Material.Neon
		end
		for _,side in {-1,1} do
			local horn=limb("EmberHorn",v(.32,.96,.34),v(.65*side,3.15,-1.62),rgb(255,193,63),-side*20)
			horn.Material=Enum.Material.Neon
		end
		Models.flame(m.PrimaryPart,2.4)
	end
	return m
end
function Models.egg(parent, cf, color)
	local m = Instance.new("Model")
	m.Name="Egg"
	local core=Models.part(m,"Shell",v(3.2,4,3.2),cf,color,Enum.PartType.Ball)
	m.PrimaryPart=core
	for i=1,5 do
		local a=i*math.pi*2/5
		local p=Models.part(m,"Fleck",v(.63,.63,.63),cf*CFrame.new(1.38*math.cos(a),.4*math.sin(2*a),1.38*math.sin(a)),color:Lerp(rgb(254,249,217),.7),Enum.PartType.Ball)
		p.Material=Enum.Material.Neon
	end
	for _,p in m:GetChildren() do p.CanCollide=false end
	m.Parent=parent
	return m
end
return Models
