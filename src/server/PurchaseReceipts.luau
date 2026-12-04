--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Profiles = require(script.Parent.Profiles)

local PurchaseReceipts = {}
local MAX_SAFE_INTEGER = 2 ^ 53 - 1
local LOAD_TIMEOUT = 20
local SAVE_TIMEOUT = 20
local SAVE_RETRY_INTERVAL = 5
local POLL_INTERVAL = 0.25
local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local PENDING = Enum.ProductPurchaseDecision.NotProcessedYet

type GetSession = (Player) -> Profiles.Session?
type Receipt = { PlayerId: number, ProductId: number, PurchaseId: string }

local function positiveInteger(value: unknown): number?
	if type(value) == "number" and value > 0 and value <= MAX_SAFE_INTEGER and value % 1 == 0 then
		return value
	end
	return nil
end

local function isSaved(session: Profiles.Session, receipt: Receipt): boolean
	local savedReceipts = session.LastSavedData.PurchaseReceipts
	return savedReceipts ~= nil and savedReceipts[receipt.PurchaseId] == receipt.ProductId
end

function PurchaseReceipts.bind(getSession: GetSession)
	local cashProduct = positiveInteger(workspace:GetAttribute("CashDeveloperProductId"))
	local cashAward = positiveInteger(workspace:GetAttribute("CashDeveloperProductAward"))
	local nextSaveAt = setmetatable({} :: { [Profiles.Session]: number }, { __mode = "k" })

	MarketplaceService.ProcessReceipt = function(receipt: Receipt): Enum.ProductPurchaseDecision
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if not player then
			return PENDING
		end

		local loadDeadline = os.clock() + LOAD_TIMEOUT
		local session = getSession(player)
		while not session and player.Parent == Players and os.clock() < loadDeadline do
			task.wait(POLL_INTERVAL)
			session = getSession(player)
		end
		if not session or not session:IsActive() or not Profiles.isPersistent() then
			return PENDING
		end
		if isSaved(session, receipt) then
			return GRANTED
		end

		local data = session.Data
		local recordedProduct = data.PurchaseReceipts[receipt.PurchaseId]
		if recordedProduct == nil then
			if not cashAward or receipt.ProductId ~= cashProduct or not (data.Cash <= MAX_SAFE_INTEGER - cashAward) then
				return PENDING
			end
			-- The wallet and receipt are written by the same profile save.
			data.Cash += cashAward
			data.PurchaseReceipts[receipt.PurchaseId] = receipt.ProductId
		elseif recordedProduct ~= receipt.ProductId then
			return PENDING
		end

		local saveDeadline = os.clock() + SAVE_TIMEOUT
		while session:IsActive() and os.clock() < saveDeadline do
			local now = os.clock()
			if now >= (nextSaveAt[session] or 0) then
				nextSaveAt[session] = now + SAVE_RETRY_INTERVAL
				session:Save()
			end
			task.wait(POLL_INTERVAL)
			if isSaved(session, receipt) then
				return GRANTED
			end
		end
		return if isSaved(session, receipt) then GRANTED else PENDING
	end
end

return PurchaseReceipts
