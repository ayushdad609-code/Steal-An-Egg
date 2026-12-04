--!strict
local EggCatalog = {}

export type Definition = {
	id: string,
	eggName: string,
	petName: string,
	biomeName: string,
	hatchSeconds: number,
	hatchCash: number,
	incomePerMinute: number,
	carryMultiplier: number,
}

local meadow: Definition = table.freeze({
	id = "Meadow", eggName = "Meadow Egg", petName = "Meadow Chick",
	biomeName = "Whispering Meadow",
	hatchSeconds = 30, hatchCash = 25, incomePerMinute = 1, carryMultiplier = 0.8,
})
local speckled: Definition = table.freeze({
	id = "Speckled", eggName = "Speckled Egg", petName = "Speckled Chick",
	biomeName = "Whispering Meadow",
	hatchSeconds = 45, hatchCash = 60, incomePerMinute = 2, carryMultiplier = 0.72,
})
local obsidian: Definition = table.freeze({
	id = "Obsidian", eggName = "Obsidian Egg", petName = "Obsidian Chick",
	biomeName = "Obsidian Cavern",
	hatchSeconds = 60, hatchCash = 100, incomePerMinute = 4, carryMultiplier = 0.68,
})
local byId = { Meadow = meadow, Speckled = speckled, Obsidian = obsidian } :: { [string]: Definition }
local byPet = {
	[meadow.petName] = meadow, [speckled.petName] = speckled, [obsidian.petName] = obsidian,
} :: { [string]: Definition }
EggCatalog.definitions = table.freeze({ meadow, speckled, obsidian })

function EggCatalog.get(id: string?): Definition
	return (if id then byId[id] else nil) or meadow
end

function EggCatalog.forPet(petName: string): Definition?
	return byPet[petName]
end

return EggCatalog
