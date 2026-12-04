--!strict
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EggCatalog = require(ReplicatedStorage.GameShared.EggCatalog)
local Profiles = require(script.Parent.Profiles)
local PurchaseReceipts = require(script.Parent.PurchaseReceipts)
local World = require(script.Parent.World)
local world = World.create()

local SHIELD_SECONDS = 60
local STARTING_WALK_SPEED = 16
local SPEED_UPGRADE_COSTS = { 50, 100, 175 }
local SPECKLED_SPAWN_CHANCE = 0.25
local OFFLINE_EFFICIENCY = 0.5
local OFFLINE_LIMIT_MS = 8 * 60 * 60 * 1000
local MILLISECONDS_PER_MINUTE = 60 * 1000

type Raid = {
	biome: World.Biome,
	home: Vector3,
	wildEgg: Part?,
	hasSpawned: boolean,
	chaseTarget: Player?,
	wakeAt: number,
}
type Carry = {
	id: string,
	definition: EggCatalog.Definition,
	egg: Part,
	humanoid: Humanoid,
	character: Model,
	walkSpeed: number,
	raid: Raid?,
	stolenFrom: { player: Player, slot: string, incubation: Profiles.Incubation }?,
}
type State = {
	baseIndex: number,
	session: Profiles.Session?,
	carry: Carry?,
	shieldUntil: number,
	nextInteractionAt: number,
	connections: { RBXScriptConnection },
	nestVisuals: { [string]: Instance },
	pendingSlots: { [string]: string },
	flushTransfers: (() -> ())?,
}

local states: { [Player]: State } = {}
local claimed: { [number]: boolean } = {}
local speedOffers: { [number]: { ProximityPrompt } } = {}
local raids: { Raid } = {}
for _, biome in world.biomes do
	table.insert(raids, { biome = biome, home = biome.guardian.Position, hasSpawned = false, wakeAt = 0 })
end
local wildRandom = Random.new()
local spawnEgg: (Raid, EggCatalog.Definition?) -> ()
local returnStolenEgg: (Carry) -> ()

local function endChase(raid: Raid, player: Player)
	if raid.chaseTarget == player then
		raid.chaseTarget = nil
		player:SetAttribute("GuardianChasing", false)
	end
end

local function rootFor(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if not character or not character:IsDescendantOf(workspace) then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	return root, humanoid
end

local function active(state: State): Profiles.Session?
	local session = state.session
	if session and session:IsActive() then
		return session
	end
	return nil
end

local function applyWalkSpeed(state: State, humanoid: Humanoid, level: number)
	local speed = STARTING_WALK_SPEED + level
	local carry = state.carry
	if carry and carry.humanoid == humanoid then
		carry.walkSpeed = speed
		humanoid.WalkSpeed = speed * carry.definition.carryMultiplier
	else
		humanoid.WalkSpeed = speed
	end
end

local function showSpeedOffer(state: State, ownedLevel: number?)
	for level, prompt in ipairs(speedOffers[state.baseIndex]) do
		prompt.Enabled = ownedLevel ~= nil and level == ownedLevel + 1
	end
end

local function interact(player: Player, state: State, part: BasePart): (BasePart?, Humanoid?)
	if states[player] ~= state or not active(state) then
		return nil, nil
	end
	local now = os.clock()
	if now < state.nextInteractionAt then
		return nil, nil
	end
	state.nextInteractionAt = now + 0.2
	local root, humanoid = rootFor(player)
	if not root or not part:IsDescendantOf(world.map) or (root.Position - part.Position).Magnitude > 11 then
		return nil, nil
	end
	return root, humanoid
end

local function petInNest(data: Profiles.Data, slot: string): Profiles.Pet?
	for _, pet in data.Pets do
		if pet.slot == slot then
			return pet
		end
	end
	return nil
end

local function nestIsFree(state: State, data: Profiles.Data, slot: string, transferId: string?): boolean
	local pending = state.pendingSlots[slot]
	return data.Incubations[slot] == nil
		and (pending == nil or pending == transferId)
		and petInNest(data, slot) == nil
end

local function availableNest(state: State, data: Profiles.Data): string?
	for index in world.bases[state.baseIndex].nests do
		if nestIsFree(state, data, tostring(index), nil) then
			return tostring(index)
		end
	end
	return nil
end

local function clearCarry(player: Player, state: State, carry: Carry, completed: boolean?)
	if state.carry ~= carry then
		return
	end
	state.carry = nil
	player:SetAttribute("CarryingEgg", false)
	player:SetAttribute("CarryingStolenEgg", false)
	if carry.humanoid.Parent then
		carry.humanoid.WalkSpeed = carry.walkSpeed
	end
	carry.egg:Destroy()
	local raid = carry.raid
	if raid then
		endChase(raid, player)
		spawnEgg(raid, if completed then nil else carry.definition)
	elseif carry.stolenFrom and not completed then
		returnStolenEgg(carry)
	end
end

local function equipCarry(player: Player, state: State, carry: Carry, root: BasePart)
	local egg = carry.egg
	state.carry = carry
	egg.Name = carry.definition.eggName
	egg.CanQuery = false
	egg.CFrame = root.CFrame * CFrame.new(0, 2.65, -1)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = egg
	weld.Parent = egg
	egg.Anchored = false
	carry.humanoid.WalkSpeed *= carry.definition.carryMultiplier
	player:SetAttribute("CarryingStolenEgg", carry.stolenFrom ~= nil)
	player:SetAttribute("GuardianExitLine", if carry.raid then carry.raid.biome.exitLineName else nil)
	player:SetAttribute("GuardianChasing", carry.raid ~= nil)
	player:SetAttribute("GuardianCaughtAt", nil)
	player:SetAttribute("CarryingEgg", true)
end

spawnEgg = function(raid: Raid, returned: EggCatalog.Definition?)
	if raid.wildEgg then
		return
	end
	local biome = raid.biome
	local eggKind = biome.eggKind
	if not returned and not eggKind and raid.hasSpawned and wildRandom:NextNumber() < SPECKLED_SPAWN_CHANCE then
		eggKind = "Speckled"
	end
	local definition = returned or EggCatalog.get(eggKind)
	raid.hasSpawned = true
	local egg = World.egg(world.map, biome.eggSpawn, definition)
	egg.Name = biome.wildEggPartName
	local eggId = HttpService:GenerateGUID(false)
	raid.wildEgg = egg
	local prompt = World.prompt(egg, "Grab egg", definition.eggName)
	prompt.Triggered:Connect(function(player: Player)
		local state = states[player]
		if not state or state.carry or raid.wildEgg ~= egg then
			return
		end
		local root, humanoid = interact(player, state, egg)
		local session = active(state)
		if not root or not humanoid or not session or not availableNest(state, session.Data) then
			return
		end

		raid.wildEgg = nil
		prompt:Destroy()
		equipCarry(player, state, {
			id = eggId, definition = definition, egg = egg, humanoid = humanoid, character = humanoid.Parent :: Model,
			walkSpeed = humanoid.WalkSpeed, raid = raid,
		}, root)
		raid.chaseTarget = player
		raid.wakeAt = os.clock() + 0.55
	end)
end

local function renderNest(state: State, data: Profiles.Data, slot: string, hatchedAt: number?)
	local previous = state.nestVisuals[slot]
	if previous then
		previous:Destroy()
		state.nestVisuals[slot] = nil
	end
	local nest = world.bases[state.baseIndex].nests[tonumber(slot) :: number]
	local incubation = data.Incubations[slot]
	local pet = petInNest(data, slot)
	local hatchAt = if incubation and not incubation.pausedSeconds then incubation.hatchAt else nil
	local free = incubation == nil and state.pendingSlots[slot] == nil and pet == nil
	nest:SetAttribute("HatchAt", hatchAt)
	nest:SetAttribute("NestFree", free)
	local prompt = nest:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.ActionText = if hatchAt then "Steal egg" elseif pet then "Store chick" else "Place egg"
		prompt.Enabled = hatchAt ~= nil or pet ~= nil or free
	end
	if incubation then
		if hatchAt then
			state.nestVisuals[slot] = World.egg(nest, nest.Position + Vector3.new(0, 1.8, 0), EggCatalog.get(incubation.eggKind))
		end
		return
	end
	if pet then
		state.nestVisuals[slot] = World.chick(nest, pet.kind, hatchedAt)
	end
end

returnStolenEgg = function(carry: Carry)
	local theft = carry.stolenFrom
	if not theft then
		return
	end
	local origin = states[theft.player]
	local session = if origin then active(origin) else nil
	local incubation = theft.incubation
	if origin and session and session.Data.Incubations[theft.slot] == incubation and incubation.pausedSeconds then
		incubation.hatchAt = workspace:GetServerTimeNow() + incubation.pausedSeconds
		incubation.pausedSeconds = nil
		renderNest(origin, session.Data, theft.slot)
		theft.player:SetAttribute("EggReturnedAt", workspace:GetServerTimeNow())
	end
end

local function reconcileIncoming(player: Player, state: State, data: Profiles.Data)
	for _, transfer in data.IncomingEggs do
		local slot = if nestIsFree(state, data, transfer.slot, transfer.id) then transfer.slot else availableNest(state, data)
		if not slot then
			-- A delayed delivery may arrive after the player filled the reserved
			-- slot on rejoin. Keep any displaced chick in their saved collection.
			for _, pet in data.Pets do
				if pet.slot ~= "" and not state.pendingSlots[pet.slot] then
					slot = pet.slot
					pet.slot = ""
					break
				end
			end
		end
		if slot then
			data.Incubations[slot] = {
				eggId = transfer.eggId, eggKind = transfer.eggKind,
				hatchAt = workspace:GetServerTimeNow() + transfer.secondsLeft,
			}
			data.IncomingEggs[transfer.id] = nil
			if state.pendingSlots[transfer.slot] == transfer.id then
				state.pendingSlots[transfer.slot] = nil
			end
			renderNest(state, data, slot)
		end
	end
	player:SetAttribute("NestsFull", availableNest(state, data) == nil)
	player:SetAttribute("PendingEggDelivery", next(state.pendingSlots) ~= nil or next(data.IncomingEggs) ~= nil)
end

local function stealEgg(player: Player, state: State, baseIndex: number, slot: string, nest: Part)
	if state.carry then
		return
	end
	local thiefSession = active(state)
	if not thiefSession or not availableNest(state, thiefSession.Data) then
		return
	end
	for owner, origin in states do
		if origin.baseIndex ~= baseIndex then
			continue
		end
		local originSession = active(origin)
		local incubation = if originSession then originSession.Data.Incubations[slot] else nil
		local now = workspace:GetServerTimeNow()
		if not originSession or not incubation or incubation.pausedSeconds or incubation.hatchAt <= now or origin.shieldUntil > now then
			return
		end
		local root, humanoid = interact(player, state, nest)
		if not root or not humanoid then
			return
		end
		incubation.pausedSeconds = incubation.hatchAt - now
		renderNest(origin, originSession.Data, slot)
		local definition = EggCatalog.get(incubation.eggKind)
		local egg = World.egg(world.map, root.Position, definition)
		local carry: Carry = {
			id = incubation.eggId, definition = definition, egg = egg, humanoid = humanoid, character = humanoid.Parent :: Model,
			walkSpeed = humanoid.WalkSpeed,
			stolenFrom = { player = owner, slot = slot, incubation = incubation },
		}
		equipCarry(player, state, carry, root)
		owner:SetAttribute("EggStolenAt", now)
		World.prompt(egg, "Recover egg", "Stolen egg").Triggered:Connect(function(defender: Player)
			if defender == owner and state.carry == carry and interact(defender, origin, egg) then
				clearCarry(player, state, carry)
			end
		end)
		return
	end
end

local function settleEconomy(player: Player, state: State, data: Profiles.Data, offline: boolean)
	local now = workspace:GetServerTimeNow()
	local nowMs = math.round(now * 1000)
	local previousMs = data.IncomeAtMs
	if type(previousMs) ~= "number" or not (previousMs > 0 and previousMs < math.huge) then
		previousMs = nowMs
	end
	local startMs = if offline then math.max(previousMs, nowMs - OFFLINE_LIMIT_MS) else previousMs
	local elapsedMs = math.max(0, nowMs - startMs)
	local efficiency = if offline then OFFLINE_EFFICIENCY else 1
	local incomePerMinute = 0
	local chickCount = 0
	local storedChickCount = 0
	local hatchedByEgg: { [string]: number } = {}
	for _, pet in data.Pets do
		local definition = EggCatalog.forPet(pet.kind)
		if definition then
			incomePerMinute += definition.incomePerMinute
			chickCount += 1
			hatchedByEgg[definition.id] = (hatchedByEgg[definition.id] or 0) + 1
			if pet.slot == "" then
				storedChickCount += 1
			end
		end
	end
	local income = elapsedMs * incomePerMinute
	local hatchAwards = 0
	for slot, incubation in data.Incubations do
		if not incubation.pausedSeconds and incubation.hatchAt <= now then
			data.Incubations[slot] = nil
			local newPet = data.Pets[incubation.eggId] == nil
			if newPet then
				local definition = EggCatalog.get(incubation.eggKind)
				local rate = definition.incomePerMinute
				data.Pets[incubation.eggId] = { kind = definition.petName, slot = slot }
				chickCount += 1
				hatchedByEgg[definition.id] = (hatchedByEgg[definition.id] or 0) + 1
				hatchAwards += definition.hatchCash
				incomePerMinute += rate
				local hatchMs = math.round(incubation.hatchAt * 1000)
				income += math.max(0, nowMs - math.max(startMs, hatchMs)) * rate
			end
			renderNest(state, data, slot, if newPet and not offline and player.Parent == Players then now else nil)
		end
	end

	local carryover = data.IncomeRemainder
	if type(carryover) ~= "number" or not (carryover >= 0 and carryover < MILLISECONDS_PER_MINUTE) then
		carryover = 0
	end
	local totalIncome = income * efficiency + carryover
	local cashEarned = math.floor(totalIncome / MILLISECONDS_PER_MINUTE)
	data.IncomeRemainder = totalIncome % MILLISECONDS_PER_MINUTE
	data.IncomeAtMs = math.max(nowMs, previousMs)
	data.Cash += cashEarned + hatchAwards

	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("CashPerMinute", incomePerMinute)
	player:SetAttribute("ChickCount", chickCount)
	player:SetAttribute("StoredChickCount", storedChickCount)
	for _, definition in EggCatalog.definitions do
		player:SetAttribute(definition.id .. "Chicks", hatchedByEgg[definition.id] or 0)
	end
	if offline then
		player:SetAttribute("OfflineEarnings", cashEarned)
	elseif hatchAwards > 0 then
		player:SetAttribute("HatchAwardTotal", (player:GetAttribute("HatchAwardTotal") :: number) + hatchAwards)
	end
end

local function clearCharacterCarry(player: Player, state: State, character: Model)
	local carry = state.carry
	if carry and carry.character == character then
		clearCarry(player, state, carry)
	end
end

local function removePlayer(player: Player)
	local state = states[player]
	if not state then
		return
	end
	local session = active(state)
	if session then
		settleEconomy(player, state, session.Data, false)
	end
	for thief, thiefState in states do
		local stolen = thiefState.carry
		if stolen and stolen.stolenFrom and stolen.stolenFrom.player == player then
			clearCarry(thief, thiefState, stolen)
		end
	end
	states[player] = nil
	for _, connection in state.connections do
		connection:Disconnect()
	end
	local carry = state.carry
	if carry then
		clearCarry(player, state, carry)
	end
	for _, visual in state.nestVisuals do
		visual:Destroy()
	end
	local base = world.bases[state.baseIndex]
	showSpeedOffer(state, nil)
	for _, nest in base.nests do
		nest:SetAttribute("HatchAt", nil)
		nest:SetAttribute("NestFree", nil)
		local prompt = nest:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = false
		end
	end
	base.label.Text = ("Base %d · Open"):format(state.baseIndex)
	claimed[state.baseIndex] = nil
	state.session = nil
	if session and session:IsActive() then
		session:EndSession()
	end
end

local function addPlayer(player: Player)
	if states[player] or player.Parent ~= Players then
		return
	end
	local baseIndex = 0
	for index in world.bases do
		if not claimed[index] then
			baseIndex = index
			break
		end
	end
	if baseIndex == 0 then
		player:Kick("This playtest has four bases. Try another server.")
		return
	end
	claimed[baseIndex] = true
	local state: State = {
		baseIndex = baseIndex, session = nil, carry = nil, shieldUntil = 0,
		nextInteractionAt = 0, connections = {}, nestVisuals = {}, pendingSlots = {},
	}
	states[player] = state
	player:SetAttribute("Base", baseIndex)
	player:SetAttribute("Cash", 0)
	player:SetAttribute("HatchAwardTotal", 0)
	player:SetAttribute("ShieldEndsAt", 0)
	player:SetAttribute("CarryingEgg", false)
	local base = world.bases[baseIndex]
	base.label.Text = player.DisplayName .. " · Base " .. baseIndex

	local function watchCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid or not humanoid:IsA("Humanoid") or states[player] ~= state or player.Character ~= character then
			return
		end
		local session = active(state)
		if session then
			applyWalkSpeed(state, humanoid, session.Data.SpeedLevel)
		end
		humanoid.Died:Once(function()
			clearCharacterCarry(player, state, character)
		end)
	end

	table.insert(state.connections, player.CharacterAdded:Connect(watchCharacter))
	table.insert(state.connections, player.CharacterRemoving:Connect(function(character)
		clearCharacterCarry(player, state, character)
	end))
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end

	local session = Profiles.open(player, function()
		return states[player] ~= state or player.Parent ~= Players
	end)
	if not session then
		if states[player] == state and player.Parent == Players then
			removePlayer(player)
			player:Kick("Your save could not load. Please rejoin.")
		end
		return
	end
	local level = session.Data.SpeedLevel
	if type(level) ~= "number" or not (level >= 0 and level <= #SPEED_UPGRADE_COSTS and level % 1 == 0) then
		level = 0
	end
	session.Data.SpeedLevel = level
	state.session = session
	player:SetAttribute("SpeedLevel", level)
	showSpeedOffer(state, level)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid then
		applyWalkSpeed(state, humanoid, level)
	end
	session.OnSessionEnd:Connect(function()
		if states[player] == state then
			removePlayer(player)
			player:Kick("Your save session ended. Please rejoin.")
		end
	end)
	for _, incubation in session.Data.Incubations do
		if incubation.pausedSeconds then
			incubation.hatchAt = workspace:GetServerTimeNow() + incubation.pausedSeconds
			incubation.pausedSeconds = nil
		end
	end
	for index in base.nests do
		renderNest(state, session.Data, tostring(index))
	end
	settleEconomy(player, state, session.Data, true)
	reconcileIncoming(player, state, session.Data)
	state.flushTransfers = Profiles.bindTransfers(session, player.UserId, function()
		if states[player] == state then
			reconcileIncoming(player, state, session.Data)
		end
	end)
	player:SetAttribute("ProfileReady", true)
end

for baseIndex, base in world.bases do
	local offers: { ProximityPrompt } = {}
	speedOffers[baseIndex] = offers
	for level, price in ipairs(SPEED_UPGRADE_COSTS) do
		local prompt = World.prompt(base.speed, "Upgrade speed", ("Level %d · $%d"):format(level, price))
		prompt.Name = "Speed Level " .. level
		prompt.Enabled = false
		offers[level] = prompt
		prompt.Triggered:Connect(function(player: Player)
			local state = states[player]
			if not state or state.baseIndex ~= baseIndex then
				return
			end
			local session = active(state)
			if not session or session.Data.SpeedLevel ~= level - 1 then
				return
			end
			local _, humanoid = interact(player, state, base.speed)
			if not humanoid then
				return
			end
			local data = session.Data
			if not (data.Cash >= price) then
				player:SetAttribute("SpeedUpgradeDeniedAt", workspace:GetServerTimeNow())
				return
			end
			data.Cash -= price
			data.SpeedLevel = level
			applyWalkSpeed(state, humanoid, level)
			showSpeedOffer(state, level)
			player:SetAttribute("Cash", data.Cash)
			player:SetAttribute("SpeedLevel", level)
			player:SetAttribute("SpeedUpgradeAt", workspace:GetServerTimeNow())
		end)
	end
	for index, nest in base.nests do
		local slot = tostring(index)
		local prompt = World.prompt(nest, "Place egg", "Nest " .. index)
		prompt.Enabled = false
		prompt.Triggered:Connect(function(player: Player)
			local state = states[player]
			if not state then
				return
			end
			if state.baseIndex ~= baseIndex then
				stealEgg(player, state, baseIndex, slot, nest)
				return
			end
			local session = active(state)
			if not session then
				return
			end
			local data = session.Data
			local pet = petInNest(data, slot)
			local carry = state.carry
			if (not pet and not carry) or not interact(player, state, nest) then
				return
			end
			if pet then
				pet.slot = ""
				renderNest(state, data, slot)
				reconcileIncoming(player, state, data)
				player:SetAttribute("ChickStoredAt", workspace:GetServerTimeNow())
				return
			end
			if not carry or not nestIsFree(state, data, slot, nil) then
				return
			end
			local theft = carry.stolenFrom
			if theft then
				local origin = states[theft.player]
				local originSession = if origin then active(origin) else nil
				local secondsLeft = theft.incubation.pausedSeconds
				if not origin or not originSession or not secondsLeft or originSession.Data.Incubations[theft.slot] ~= theft.incubation then
					clearCarry(player, state, carry)
					return
				end
				local transferId = HttpService:GenerateGUID(false)
				state.pendingSlots[slot] = transferId
				originSession.Data.OutgoingEggs[transferId] = {
					id = transferId, eggId = carry.id, eggKind = carry.definition.id, sourceId = theft.player.UserId,
					targetId = player.UserId, slot = slot, secondsLeft = secondsLeft,
				}
				originSession.Data.Incubations[theft.slot] = nil
				clearCarry(player, state, carry, true)
				renderNest(origin, originSession.Data, theft.slot)
				reconcileIncoming(theft.player, origin, originSession.Data)
				originSession:Save()
			else
				data.Incubations[slot] = {
					eggId = carry.id, eggKind = carry.definition.id,
					hatchAt = workspace:GetServerTimeNow() + carry.definition.hatchSeconds,
				}
				clearCarry(player, state, carry, true)
			end
			renderNest(state, data, slot)
			reconcileIncoming(player, state, data)
		end)
	end
	World.prompt(base.shield, "Activate shield", "Base shield").Triggered:Connect(function(player: Player)
		local state = states[player]
		local now = workspace:GetServerTimeNow()
		if state and state.baseIndex == baseIndex and now >= state.shieldUntil and interact(player, state, base.shield) then
			state.shieldUntil = now + SHIELD_SECONDS
			player:SetAttribute("ShieldEndsAt", state.shieldUntil)
		end
	end)
end

for _, raid in raids do
	spawnEgg(raid)
end
PurchaseReceipts.bind(function(player)
	local state = states[player]
	return if state and player:GetAttribute("ProfileReady") == true then active(state) else nil
end)
Players.PlayerRemoving:Connect(removePlayer)
Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end

local function stepGuardian(raid: Raid, dt: number)
	local biome = raid.biome
	local guardianPosition = biome.guardian.Position
	local target = raid.chaseTarget
	local destination = raid.home
	local speed = 18
	local color = biome.sleepColor
	if target then
		local state = states[target]
		local root = rootFor(target)
		local carry = if state then state.carry else nil
		if not root or not state or not carry or carry.raid ~= raid
			or (root.Position.Z - biome.safeBoundaryZ) * biome.outward <= 0 then
			endChase(raid, target)
		elseif os.clock() >= raid.wakeAt then
			destination = Vector3.new(root.Position.X, raid.home.Y, root.Position.Z)
			speed = biome.chaseSpeed
			color = Color3.fromRGB(225, 108, 85)
			if (destination - guardianPosition).Magnitude <= 4 and math.abs(root.Position.Y - guardianPosition.Y) < 6 then
				clearCarry(target, state, carry)
				target:SetAttribute("GuardianCaughtAt", workspace:GetServerTimeNow())
				destination = raid.home
			end
		end
	end
	local offset = destination - guardianPosition
	if offset.Magnitude > 0 then
		biome.moveGuardian(guardianPosition + offset.Unit * math.min(offset.Magnitude, speed * dt))
	end
	biome.guardian.Color = color
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	for _, raid in raids do
		stepGuardian(raid, dt)
	end
	elapsed += dt
	if elapsed >= 0.2 then
		elapsed = 0
		for player, state in states do
			local session = active(state)
			if session then
				settleEconomy(player, state, session.Data, false)
				if next(session.Data.IncomingEggs) then
					reconcileIncoming(player, state, session.Data)
				end
				if state.flushTransfers then
					state.flushTransfers()
				end
			end
		end
	end
end)
