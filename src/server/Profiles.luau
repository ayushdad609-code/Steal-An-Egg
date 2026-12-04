--!strict
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

export type Incubation = { eggId: string, eggKind: string?, hatchAt: number, pausedSeconds: number? }
export type Pet = { kind: string, slot: string }
export type Transfer = {
	id: string,
	eggId: string,
	eggKind: string?,
	sourceId: number,
	targetId: number,
	slot: string,
	secondsLeft: number,
}
export type Data = {
	Cash: number,
	SpeedLevel: number,
	IncomeAtMs: number,
	IncomeRemainder: number,
	Incubations: { [string]: Incubation },
	Pets: { [string]: Pet },
	OutgoingEggs: { [string]: Transfer },
	IncomingEggs: { [string]: Transfer },
	ReceivedTransfers: { [string]: boolean },
	PurchaseReceipts: { [string]: number },
}

type SessionConnection = { Disconnect: (SessionConnection) -> () }
type SessionSignal<T...> = { Connect: (SessionSignal<T...>, (T...) -> ()) -> SessionConnection }
type SavedData = {
	OutgoingEggs: { [string]: Transfer }?,
	ReceivedTransfers: { [string]: boolean }?,
	PurchaseReceipts: { [string]: number }?,
}
type Profile = {
	Data: Data,
	LastSavedData: SavedData,
	Reconcile: (Profile) -> (),
	AddUserId: (Profile, number) -> (),
	IsActive: (Profile) -> boolean,
	EndSession: (Profile) -> (),
	Save: (Profile) -> (),
	MessageHandler: (Profile, (unknown, () -> ()) -> ()) -> (),
	OnSessionEnd: SessionSignal<>,
	OnAfterSave: SessionSignal<SavedData>,
}

type Store = {
	StartSessionAsync: (Store, string, { Cancel: () -> boolean }) -> Profile?,
	MessageAsync: (Store, string, { [string]: any }) -> boolean,
	Mock: Store,
}

local ProfileStore = require(ServerScriptService.Packages.ProfileStore) :: {
	New: (string, Data) -> Store,
	DataStoreState: string,
}
local template: Data = {
	Cash = 0, SpeedLevel = 0, IncomeAtMs = 0, IncomeRemainder = 0, Incubations = {}, Pets = {},
	OutgoingEggs = {}, IncomingEggs = {}, ReceivedTransfers = {},
	PurchaseReceipts = {},
}
local store = ProfileStore.New("StealAnEgg_Playtest_1", template)
local useMock = RunService:IsStudio() and workspace:GetAttribute("UsePersistentPlaytestData") ~= true
if useMock then
	store = store.Mock
end

local Profiles = {}
export type Session = Profile

function Profiles.isPersistent(): boolean
	return not useMock and ProfileStore.DataStoreState == "Access"
end

local function key(userId: number): string
	return "player_" .. userId
end

function Profiles.open(player: Player, cancelled: () -> boolean): Profile?
	local profile = store:StartSessionAsync(key(player.UserId), { Cancel = cancelled })
	if profile == nil then
		return nil
	end
	if cancelled() then
		profile:EndSession()
		return nil
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	return profile
end

function Profiles.bindTransfers(profile: Profile, userId: number, onIncoming: () -> ()): () -> ()
	local retryAt: { [string]: number } = {}
	local waitingForSave: { [string]: Transfer } = {}

	local function flush()
		local now = os.clock()
		for id, transfer in pairs(profile.LastSavedData.OutgoingEggs or {}) do
			if profile.Data.OutgoingEggs[id] and now >= (retryAt[id] or 0) then
				retryAt[id] = math.huge
				task.spawn(function()
					store:MessageAsync(key(transfer.targetId), { kind = "EggTransfer", transfer = transfer })
					if retryAt[id] then
						retryAt[id] = os.clock() + 120
					end
				end)
			end
		end
		for id, transfer in waitingForSave do
			if (profile.LastSavedData.ReceivedTransfers or {})[id] then
				waitingForSave[id] = nil
				task.spawn(function()
					store:MessageAsync(key(transfer.sourceId), {
						kind = "EggTransferReceipt", id = id, targetId = userId,
					})
				end)
			end
		end
	end

	profile.OnAfterSave:Connect(flush)
	profile:MessageHandler(function(raw, processed)
		if not profile:IsActive() or type(raw) ~= "table" then
			return
		end
		local message = raw :: { [string]: any }
		if message.kind == "EggTransfer" then
			local candidate = message.transfer
			if type(candidate) ~= "table" or candidate.targetId ~= userId
				or type(candidate.id) ~= "string" or type(candidate.eggId) ~= "string"
				or (candidate.eggKind ~= nil and type(candidate.eggKind) ~= "string")
				or type(candidate.sourceId) ~= "number" or type(candidate.secondsLeft) ~= "number"
				or not (candidate.secondsLeft > 0 and candidate.secondsLeft < math.huge)
				or (candidate.slot ~= "1" and candidate.slot ~= "2" and candidate.slot ~= "3") then
				return
			end
			local transfer: Transfer = candidate
			if not profile.Data.ReceivedTransfers[transfer.id] then
				profile.Data.ReceivedTransfers[transfer.id] = true
				profile.Data.IncomingEggs[transfer.id] = transfer
				onIncoming()
			end
			waitingForSave[transfer.id] = transfer
		elseif message.kind == "EggTransferReceipt" and type(message.id) == "string" then
			local transfer = profile.Data.OutgoingEggs[message.id]
			if transfer and transfer.targetId == message.targetId then
				profile.Data.OutgoingEggs[message.id] = nil
				retryAt[message.id] = nil
			end
		else
			return
		end
		processed()
		profile:Save()
		flush()
	end)
	flush()
	return flush
end

return Profiles
