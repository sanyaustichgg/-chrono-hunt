local rgb = Color3.fromRGB
local config = {
	Range = 84, Flight = 0.22, Pull = 0.63, Reload = 0.38, Respawn = 4,
	CaptureMode = "Guided", -- "Direct" возвращает прежний захват по лучу.
	Guided = {Duration=4.5, Speed=58, TurnRate=2.25, InputInterval=.05, CameraBlend=.28, Fov=92},
	Eggs = {Count=7, FireChance=.055, FireWeights={25,25,25,16,6}, ExclusiveWeight=8, ExclusiveId="emberhorn"},
	Hatch = 1.65, IcePrice = 120, Pens = 3, GoldChance = 0.055, GoldIncome = 2,
	Luck = {{1,65},{2,23},{3,8},{5,3},{10,1}},
	Sizes = {{"Маленький",25,0.82,0.85},{"Средний",60,1,1},{"Крупный",15,1.22,1.35}},
	Rarities = {"Common","Uncommon","Rare","Epic","Legendary"},
	Colors = {rgb(185,211,198),rgb(130,234,159),rgb(106,202,255),rgb(212,154,255),rgb(255,199,92)},
	Weights = {58,27,10,4,1},
	Biomes = {
		{Id="Jungle", Name="Долина папоротников", Z=-42, Shell=rgb(255,208,125)},
		{Id="Ice", Name="Ледниковый предел", Z=-134, Shell=rgb(145,227,255)},
	},
	Species = {},
}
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
species("emberhorn","Огнерог","Jungle",5,72,"ember",rgb(205,65,41))
return config
