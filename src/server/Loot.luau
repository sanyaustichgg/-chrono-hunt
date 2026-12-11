local cfg = require(game.ReplicatedStorage.Chrono.Config)
local rng = Random.new()
local Loot = {}
local function weighted(rows)
	local total = 0
	for _,row in rows do total += row[2] end
	local roll = rng:NextNumber()*total
	for _,row in rows do
		roll -= row[2]
		if roll <= 0 then return row,total end
	end
	return rows[#rows],total
end

function Loot.distribution(biome, luck, fire)
	local rows = {}
	for id,spec in cfg.Species do
		if id == cfg.Eggs.ExclusiveId and fire then
			table.insert(rows,{id,cfg.Eggs.ExclusiveWeight*luck})
		elseif id ~= cfg.Eggs.ExclusiveId and spec.Biome == biome then
			local weight = (if fire then cfg.Eggs.FireWeights else cfg.Weights)[spec.Tier]
			if spec.Tier >= 3 then weight *= luck end
			table.insert(rows,{id,weight})
		end
	end
	return rows
end

-- boost (скиллчек) умножает веса множителей удачи выше ×1.
function Loot.roll(biome, fire, boost)
	local luckRows = {}
	for _,row in cfg.Luck do
		table.insert(luckRows,{row[1], if row[1] > 1 then row[2]*(boost or 1) else row[2]})
	end
	local luck = weighted(luckRows)[1]
	local row,total = weighted(Loot.distribution(biome,luck,fire))
	local spec = cfg.Species[row[1]]
	local size = weighted(cfg.Sizes)
	local gold = rng:NextNumber() < cfg.GoldChance
	return {Species=spec.Id, Luck=luck, Chance=row[2]/total, Size=size[1], Scale=size[3],
		Gold=gold, Income=math.round(spec.Income*size[4]*(if gold then cfg.GoldIncome else 1)), Slot=0}
end
return Loot
