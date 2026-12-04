--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EggCatalog = require(ReplicatedStorage.GameShared.EggCatalog)
local World = {}

export type Biome = {
	wildEggPartName: string,
	eggKind: string?,
	eggSpawn: Vector3,
	exitLineName: string,
	safeBoundaryZ: number,
	outward: number,
	guardian: Part,
	moveGuardian: (Vector3) -> (),
	sleepColor: Color3,
	chaseSpeed: number,
}

local function part(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local item = Instance.new("Part")
	item.Name = name
	item.Size = size
	item.Position = position
	item.Color = color
	item.Anchored = true
	item.TopSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

local function worldLabel(anchor: BasePart, title: string, offset: number, distance: number): TextLabel
	local label = Instance.new("BillboardGui")
	label.Size = UDim2.fromOffset(190, 36)
	label.StudsOffset = Vector3.new(0, offset, 0)
	label.MaxDistance = distance
	label.AlwaysOnTop = true
	label.Parent = anchor
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.25
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.Text = title
	text.Parent = label
	return text
end

local function makeGuardian(parent: Instance, name: string, home: Vector3, color: Color3, crest: Color3): (Part, (Vector3) -> ())
	local guardian = part(parent, name, Vector3.new(6, 7, 6), home, color)
	guardian.CanCollide = false
	local crestOffset = Vector3.new(0, 3.8, 0)
	local face = part(guardian, "Crest", Vector3.new(2, 1.5, 3), home + crestOffset, crest)
	face.CanCollide = false
	face.CanQuery = false
	face.CanTouch = false
	return guardian, function(position: Vector3)
		guardian.Position = position
		face.Position = position + crestOffset
	end
end

function World.prompt(parent: BasePart, action: string, name: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = name
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

function World.egg(parent: Instance, position: Vector3, definition: EggCatalog.Definition): Part
	local speckled = definition.id == "Speckled"
	local obsidian = definition.id == "Obsidian"
	local size = if obsidian then Vector3.new(3, 3.6, 3) elseif speckled then Vector3.new(2.8, 3.6, 2.8) else Vector3.new(2.5, 3.4, 2.5)
	local color = if obsidian then Color3.fromRGB(88, 182, 192) elseif speckled then Color3.fromRGB(182, 157, 237) else Color3.fromRGB(255, 225, 155)
	local egg = part(parent, definition.eggName, size, position, color)
	egg:SetAttribute("EggName", definition.eggName)
	egg.Shape = Enum.PartType.Ball
	egg.CanCollide = false
	egg.CanTouch = false
	egg.Massless = true
	return egg
end

function World.chick(nest: BasePart, petName: string, hatchedAt: number?): Model
	local speckled = petName == "Speckled Chick"
	local obsidian = petName == "Obsidian Chick"
	local chick = Instance.new("Model")
	chick.Name = petName
	chick.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local perch = nest.Position + Vector3.new(0, nest.Size.Y / 2, 0)
	local bodyColor = if obsidian then Color3.fromRGB(58, 91, 111) elseif speckled then Color3.fromRGB(159, 116, 215) else Color3.fromRGB(250, 196, 72)
	local down = if obsidian then Color3.fromRGB(141, 233, 221) elseif speckled then Color3.fromRGB(221, 203, 250) else Color3.fromRGB(255, 226, 123)
	local orange = Color3.fromRGB(235, 128, 47)
	local ink = Color3.fromRGB(41, 35, 42)
	local shine = Color3.fromRGB(255, 248, 221)

	local function sphere(name: string, size: Vector3, offset: Vector3, color: Color3): Part
		local piece = part(chick, name, size, perch + offset, color)
		piece.Shape = Enum.PartType.Ball
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		return piece
	end

	chick.PrimaryPart = sphere("Body", Vector3.new(2.2, 1.75, 2.15), Vector3.new(0, 0.98, -0.15), bodyColor)
	sphere("Head", Vector3.new(1.68, 1.65, 1.62), Vector3.new(0, 1.94, 0.32), down)
	sphere("Beak", Vector3.new(0.55, 0.3, 0.52), Vector3.new(0, 1.78, 1.12), orange)
	sphere("Tail", Vector3.new(0.82, 0.78, 0.83), Vector3.new(0, 1.22, -1.02), bodyColor)
	sphere("Crest", Vector3.new(0.43, 0.48, 0.5), Vector3.new(0, 2.68, 0.23), bodyColor)
	if obsidian then
		sphere("Crystal crest", Vector3.new(0.3, 0.77, 0.3), Vector3.new(0, 2.81, 0.17), down)
	end
	for _, side in { -1, 1 } do
		local sideName = if side < 0 then "Left " else "Right "
		sphere(sideName .. "wing", Vector3.new(0.63, 0.79, 1.1), Vector3.new(side * 0.94, 1.02, -0.18), down)
		sphere(sideName .. "foot", Vector3.new(0.69, 0.3, 0.91), Vector3.new(side * 0.48, 0.17, 0.46), orange)
		sphere(sideName .. "eye", Vector3.new(0.28, 0.34, 0.24), Vector3.new(side * 0.45, 2.07, 0.98), ink)
		sphere(sideName .. "eye glint", Vector3.new(0.08, 0.09, 0.07), Vector3.new(side * 0.45 - 0.045, 2.12, 1.087), shine)
		if speckled then
			sphere(sideName .. "cheek speckle", Vector3.new(0.18, 0.15, 0.12), Vector3.new(side * 0.6, 1.79, 0.9), bodyColor)
			sphere(sideName .. "wing speckle", Vector3.new(0.18, 0.15, 0.18), Vector3.new(side * 1.21, 1.12, 0.03), bodyColor)
		end
	end
	if hatchedAt then
		chick:SetAttribute("HatchedAt", hatchedAt)
		chick:AddTag("MeadowChickHatch")
	end
	chick.Parent = nest
	return chick
end

function World.create()
	local map = Instance.new("Folder")
	map.Name = "FirstPlaytest"
	map.Parent = workspace
	local grass = Color3.fromRGB(113, 148, 101)
	local stone = Color3.fromRGB(151, 157, 168)
	local blue = Color3.fromRGB(120, 233, 232)
	part(map, "Safe Plaza", Vector3.new(104, 2, 86), Vector3.new(0, -1, -12), stone)
	part(map, "Whispering Meadow", Vector3.new(120, 2, 100), Vector3.new(0, -1, 81), grass)
	part(map, "Safe Zone Line", Vector3.new(104, 0.15, 2), Vector3.new(0, 0.05, 30), blue)
	part(map, "Cavern Safe Zone Line", Vector3.new(96, 0.15, 2), Vector3.new(0, 0.05, -54), blue)
	local cavern = Instance.new("Folder")
	cavern.Name = "Obsidian Cavern"
	cavern.Parent = map
	local rock = Color3.fromRGB(48, 52, 70)
	part(cavern, "Cavern Floor", Vector3.new(96, 2, 88), Vector3.new(0, -1, -99), rock)
	part(cavern, "Crystal Trail", Vector3.new(14, 0.16, 54), Vector3.new(0, 0, -83), Color3.fromRGB(68, 78, 97))
	part(cavern, "Cavern Back Wall", Vector3.new(96, 14, 4), Vector3.new(0, 7, -141), rock)
	for _, side in { -1, 1 } do
		part(cavern, "Entry Pillar", Vector3.new(7, 12, 7), Vector3.new(side * 12, 6, -59), rock)
		part(cavern, "Side Wall", Vector3.new(9, 10, 88), Vector3.new(side * 39, 5, -99), rock)
		for index, z in ipairs({ -70, -83, -99, -119 }) do
			local crystal = part(cavern, "Glowing Crystal", Vector3.new(1.5, 3.5 + index * 0.5, 1.5), Vector3.new(side * (13 + index * 2), 2, z), blue)
			crystal.Material = Enum.Material.Neon
			crystal.Orientation = Vector3.new(index * 9, 18, side * 21)
		end
	end
	local entrance = part(cavern, "Entry Arch", Vector3.new(29, 3, 7), Vector3.new(0, 11, -59), rock)
	worldLabel(entrance, "Obsidian Cavern", 3, 120)
	local meadowPost = part(map, "Meadow Sign", Vector3.new(1.4, 3, 1.4), Vector3.new(-11, 1.5, 28), Color3.fromRGB(116, 97, 72))
	worldLabel(meadowPost, "Whispering Meadow", 3, 90)
	local spawn = Instance.new("SpawnLocation")
	spawn.Position = Vector3.new(0, 0.5, -12)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = map
	local bases = {}
	for index, center in ipairs({
		Vector3.new(-31, 0, 8), Vector3.new(31, 0, 8),
		Vector3.new(-31, 0, -34), Vector3.new(31, 0, -34),
	}) do
		local base = Instance.new("Folder")
		base.Name = "Base " .. index
		base.Parent = map
		local floor = part(base, "Floor", Vector3.new(26, 1, 19), center, Color3.fromRGB(90, 104, 122))
		part(base, "Back Wall", Vector3.new(26, 5, 1), center + Vector3.new(0, 3, -9), stone)
		local nests: {Part} = {}
		for slot = 1, 3 do
			local nest = part(base, "Nest " .. slot, Vector3.new(4, 0.5, 4), center + Vector3.new((slot - 2) * 7, 0.75, -2), Color3.fromRGB(173, 120, 80))
			nest:AddTag("NestPad")
			table.insert(nests, nest)
		end
		local shield = part(base, "Shield Button", Vector3.new(3, 1, 3), center + Vector3.new(9, 1, 6), Color3.fromRGB(86, 196, 222))
		local speed = part(base, "Speed Upgrade", Vector3.new(3, 1, 3), center + Vector3.new(-9, 1, 6), Color3.fromRGB(134, 214, 119))
		local text = worldLabel(floor, base.Name .. " · Open", 5, 80)
		table.insert(bases, { floor = floor, nests = nests, shield = shield, speed = speed, label = text })
	end

	local meadowGuardian, moveMeadowGuardian = makeGuardian(map, "Meadow Guardian", Vector3.new(0, 3.5, 91), stone, Color3.fromRGB(202, 112, 93))
	local caveColor = Color3.fromRGB(83, 93, 121)
	local caveGuardian, moveCaveGuardian = makeGuardian(cavern, "Cavern Guardian", Vector3.new(0, 3.5, -108), caveColor, blue)
	local biomes: { Biome } = {
		{
			wildEggPartName = "Wild Meadow Egg", eggSpawn = Vector3.new(0, 1.7, 77),
			exitLineName = "Safe Zone Line", safeBoundaryZ = 31, outward = 1,
			guardian = meadowGuardian, moveGuardian = moveMeadowGuardian, sleepColor = stone, chaseSpeed = 15,
		},
		{
			wildEggPartName = "Wild Cavern Egg", eggKind = "Obsidian", eggSpawn = Vector3.new(0, 1.9, -87),
			exitLineName = "Cavern Safe Zone Line", safeBoundaryZ = -55, outward = -1,
			guardian = caveGuardian, moveGuardian = moveCaveGuardian, sleepColor = caveColor, chaseSpeed = 16.8,
		},
	}
	return { map = map, bases = bases, biomes = biomes }
end
return World
