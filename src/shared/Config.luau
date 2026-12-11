local rgb = Color3.fromRGB
local config = {
	Reload = 0.38, Respawn = 4,
	-- Бросок: дальность = (BaseRange + Strength*PerStrength) * множитель скиллчека, отсчёт от края лагеря (OriginZ) по -Z.
	-- Крюк висит над центром локации Hover секунд.
	Throw = {OriginZ=4, BaseRange=80, PerStrength=.4, Flight=.7, Hover=8, Height=34,
		CameraHeight=58, CameraBack=26, CameraBlend=.45, Fov=70, PullSpeed=170},
	-- Зелёная зона броска у края лагеря: бросать можно только отсюда.
	ThrowZone = {X=0, Z=11, Width=40, Depth=12},
	-- Скиллчек: бегунок ходит 0→1→0 за 2*Period секунд. Края Red — промах, зелёная зона Green
	-- со случайным центром, в её середине Perfect. Tolerance — допуск задержки сети при проверке на сервере.
	Skill = {Period=.75, Timeout=5, Red=.13, Green=.18, Perfect=.06, Tolerance=.4,
		Grades = {
			Perfect={Name="Идеально!", Distance=1.25, Luck=3},
			Good={Name="Отлично", Distance=1.12, Luck=1.8},
			Ok={Name="Неплохо", Distance=1, Luck=1},
			Bad={Name="Промах", Distance=.7, Luck=1},
		}},
	-- Личный тир: на коврике каждую секунду даёт силу, уровень повышается за монеты.
	Training = {Cost=30, CostGrowth=1.6, GainPower=1.35, MaxLevel=60},
	Eggs = {Count=7, FireChance=.055, FireWeights={25,25,25,16,6}, ExclusiveWeight=8, ExclusiveId="emberhorn"},
	Hatch = 1.65, Pens = 3, GoldChance = 0.055, GoldIncome = 2,
	Luck = {{1,65},{2,23},{3,8},{5,3},{10,1}},
	Sizes = {{"Маленький",25,0.82,0.85},{"Средний",60,1,1},{"Крупный",15,1.22,1.35}},
	Rarities = {"Common","Uncommon","Rare","Epic","Legendary"},
	Colors = {rgb(185,211,198),rgb(130,234,159),rgb(106,202,255),rgb(212,154,255),rgb(255,199,92)},
	Weights = {58,27,10,4,1},
	Biomes = {
		{Id="Jungle", Name="Долина папоротников", Z=-42, Shell=rgb(255,208,125)},
		{Id="Ice", Name="Ледниковый предел", Z=-134, Shell=rgb(145,227,255)},
		{Id="Volcano", Name="Вулканическая пустошь", Z=-226, Shell=rgb(196,98,70)},
		{Id="Sky", Name="Небесный архипелаг", Z=-318, Shell=rgb(232,222,255)},
	},
	BiomeDepth = 92,
	Species = {},
}
-- Максимальная дальность броска при данной силе.
function config.range(strength)
	return config.Throw.BaseRange + math.max(strength or 0,0)*config.Throw.PerStrength
end
-- Локация, на которую падает крюк, пролетевший distance от края лагеря.
function config.landing(distance)
	local z=config.Throw.OriginZ-distance
	for i,zone in config.Biomes do
		if math.abs(z-zone.Z)<=config.BiomeDepth/2 or i==#config.Biomes then return zone,i end
	end
end
-- Сила в секунду на коврике тира данного уровня.
function config.trainGain(level)
	return math.max(1,math.floor(level^config.Training.GainPower))
end
-- Цена перехода тира с level на level+1.
function config.trainCost(level)
	return math.round(config.Training.Cost*config.Training.CostGrowth^(level-1))
end
-- Положение бегунка скиллчека через t секунд после старта.
function config.pointer(t)
	local x=(math.max(t,0)/config.Skill.Period)%2
	return 1-math.abs(x-1)
end
-- Оценка попадания: позиция бегунка и центр зелёной зоны.
function config.grade(pos,center)
	local s=config.Skill
	local d=math.abs(pos-center)
	local key=if d<=s.Perfect/2 then "Perfect" elseif d<=s.Green/2 then "Good"
		elseif pos<s.Red or pos>1-s.Red then "Bad" else "Ok"
	return s.Grades[key],key
end
-- Сила, с которой крюк впервые долетает до локации (без бонуса скиллчека).
function config.need(index)
	return math.max(0,math.ceil(((index-1)*config.BiomeDepth+.01-config.Throw.BaseRange)/config.Throw.PerStrength))
end
local function species(id, name, biome, tier, income, model, color)
	config.Species[id] = {Id=id, Name=name, Biome=biome, Tier=tier, Income=income, Model=model, Color=color}
end
species("fernling","Папоротникозавр","Jungle",1,2,"crest",rgb(97,171,103))
species("amberscale","Янтарный гребень","Jungle",2,4,"sail",rgb(211,135,67))
species("trihorn","Мшистый трицератопс","Jungle",3,7,"horn",rgb(88,157,150))
species("longneck","Лиловый диплодок","Jungle",4,13,"neck",rgb(170,131,197))
species("sunwing","Солнечный птерозавр","Jungle",5,26,"wing",rgb(235,163,70))
species("hare","Полярный заяц","Ice",1,6,"ears",rgb(215,228,237))
species("fox","Снежная лисица","Ice",2,10,"fox",rgb(160,194,225))
species("tuskcat","Саблезубый кот","Ice",3,17,"fang",rgb(185,154,123))
species("elk","Северный олень","Ice",4,29,"antlers",rgb(159,132,108))
species("mammoth","Лазурный мамонт","Ice",5,48,"trunk",rgb(109,128,172))
species("ashling","Пепельный ящер","Volcano",1,9,"crest",rgb(92,84,82))
species("basaltback","Базальтовый стегозавр","Volcano",2,16,"sail",rgb(64,60,66))
species("lavahorn","Лавовый трицератопс","Volcano",3,27,"horn",rgb(196,78,44))
species("obsidiancat","Обсидиановый смилодон","Volcano",4,46,"fang",rgb(45,38,58))
species("magmammoth","Магмовый мамонт","Volcano",5,80,"trunk",rgb(168,58,36))
species("cloudhare","Облачный зайчонок","Sky",1,14,"ears",rgb(244,246,255))
species("windfox","Ветряная лисица","Sky",2,24,"fox",rgb(176,214,255))
species("featherling","Перистый ящер","Sky",3,40,"crest",rgb(150,226,214))
species("stormelk","Грозовой олень","Sky",4,70,"antlers",rgb(124,118,196))
species("starwing","Звёздный птерозавр","Sky",5,120,"wing",rgb(255,226,128))
species("emberhorn","Огнерог","Jungle",5,72,"ember",rgb(205,65,41))
return config
