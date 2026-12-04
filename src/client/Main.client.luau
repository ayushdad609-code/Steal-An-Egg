--!strict
local Players = game:GetService("Players")
local EggCodex = require(script.Parent.EggCodex)
local HatchEffects = require(script.Parent.HatchEffects)
local ObjectiveGuide = require(script.Parent.ObjectiveGuide)
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "PlaytestHud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local panel = Instance.new("Frame")
panel.Position = UDim2.fromOffset(16, 12)
panel.Size = UDim2.new(1, -32, 0, 116)
panel.BackgroundColor3 = Color3.fromRGB(25, 34, 44)
panel.Parent = gui
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(365, 136)
sizeLimit.Parent = panel
local corners = Instance.new("UICorner")
corners.CornerRadius = UDim.new(0, 10)
corners.Parent = panel

local function row(y: number, height: number, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(12, y)
	label.Size = UDim2.new(1, -24, 0, height)
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = color
	label.TextSize = size
	label.Font = Enum.Font.GothamMedium
	label.TextWrapped = true
	label.Text = ""
	label.Parent = panel
	return label
end

local white = Color3.fromRGB(240, 245, 250)
local danger = Color3.fromRGB(255, 169, 137)
local status = row(8, 24, 16, white)
local shield = row(34, 20, 15, Color3.fromRGB(145, 226, 245))
local collection = row(55, 19, 14, white)
collection.Visible = false
local guidance = row(55, 34, 15, white)
local feedback = row(89, 20, 14, Color3.fromRGB(255, 218, 139))
local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
local showObjective = ObjectiveGuide.create(gui, playerGui)
HatchEffects.bind(gui)
local codexButton = EggCodex.bind(gui, player)
codexButton.Position = UDim2.fromOffset(16, 136)

local feedbackUntil = 0
local showedOfflineEarnings = false
local showingCollection = false
local lastAwardTotal = player:GetAttribute("HatchAwardTotal") or 0
player:GetAttributeChangedSignal("HatchAwardTotal"):Connect(function()
	local total = player:GetAttribute("HatchAwardTotal")
	if typeof(total) == "number" and typeof(lastAwardTotal) == "number" and total > lastAwardTotal then
		feedback.Text = ("Chick hatched!  +$%d"):format(total - lastAwardTotal)
		feedbackUntil = os.clock() + 4
	end
	lastAwardTotal = total
end)
player:GetAttributeChangedSignal("ChickStoredAt"):Connect(function()
	feedback.Text = "Chick stored. It keeps earning."
	feedbackUntil = os.clock() + 4
end)
player:GetAttributeChangedSignal("SpeedUpgradeAt"):Connect(function()
	feedback.Text = "Speed upgraded."
	feedbackUntil = os.clock() + 4
end)
player:GetAttributeChangedSignal("SpeedUpgradeDeniedAt"):Connect(function()
	feedback.Text = "You need more Cash for that upgrade."
	feedbackUntil = os.clock() + 4
end)

while gui.Parent do
	local base = player:GetAttribute("Base")
	local now = workspace:GetServerTimeNow()
	local deadline = player:GetAttribute("ShieldEndsAt")
	local caughtAt = player:GetAttribute("GuardianCaughtAt")
	local stolenAt = player:GetAttribute("EggStolenAt")
	local returnedAt = player:GetAttribute("EggReturnedAt")
	local rate = player:GetAttribute("CashPerMinute")
	local offlineEarnings = player:GetAttribute("OfflineEarnings")
	local chickCount = player:GetAttribute("ChickCount")
	local storedCount = player:GetAttribute("StoredChickCount")
	local chicks = if typeof(chickCount) == "number" then chickCount else 0
	local stored = if typeof(storedCount) == "number" then storedCount else 0
	local hasCollection = chicks > 0
	if hasCollection ~= showingCollection then
		showingCollection = hasCollection
		collection.Visible = hasCollection
		local offset = if hasCollection then 20 else 0
		panel.Size = UDim2.new(1, -32, 0, 116 + offset)
		guidance.Position = UDim2.fromOffset(12, 55 + offset)
		feedback.Position = UDim2.fromOffset(12, 89 + offset)
		codexButton.Position = UDim2.fromOffset(16, 136 + offset)
	end
	if hasCollection then
		local name = if chicks == 1 then "chick" else "chicks"
		collection.Text = ("%d %s   ·   %d stored"):format(chicks, name, stored)
	end
	local map = workspace:FindFirstChild("FirstPlaytest")
	local baseModel = if map and typeof(base) == "number" then map:FindFirstChild("Base " .. base) else nil
	local root = ObjectiveGuide.findPart(player.Character, "HumanoidRootPart")
	local freeNest, incubatingNest, hatchAt = ObjectiveGuide.findNests(baseModel, if root then root.Position else nil)
	local objective: BasePart? = nil
	local objectiveTitle = ""
	local showNear = false
	local firstHatch = typeof(rate) ~= "number" or rate == 0
	local remaining = if typeof(deadline) == "number" then math.max(0, math.ceil(deadline - now)) else 0
	if typeof(base) == "number" then
		local rateText = if typeof(rate) == "number" and rate > 0 then ("   ·   +$%d/min"):format(rate) else ""
		status.Text = ("Base %d   ·   $%s%s"):format(base, tostring(player:GetAttribute("Cash") or 0), rateText)
	else
		status.Text = "Getting your base…"
	end
	shield.Text = if remaining > 0 then ("Shield active · %ds"):format(remaining) else "Shield ready · Use your base button"
	guidance.TextColor3 = white
	if player:GetAttribute("ProfileReady") ~= true then
		guidance.Text = "Loading your save…"
	elseif typeof(stolenAt) == "number" and now - stolenAt < 5 and (typeof(returnedAt) ~= "number" or returnedAt < stolenAt) then
		guidance.Text = "Egg stolen! Get close and tap Recover egg."
		guidance.TextColor3 = danger
	elseif player:GetAttribute("CarryingEgg") == true then
		objective = freeNest
		objectiveTitle = "Your open nest"
		if player:GetAttribute("CarryingStolenEgg") == true then
			guidance.Text = "Take the stolen egg to your nest."
		elseif player:GetAttribute("GuardianChasing") ~= false then
			local exitLine = player:GetAttribute("GuardianExitLine")
			objective = ObjectiveGuide.findPart(map, if typeof(exitLine) == "string" then exitLine else "Safe Zone Line")
			objectiveTitle = "Safe zone"
			showNear = true
			guidance.Text = "Cross the blue line!"
			guidance.TextColor3 = danger
		elseif not freeNest and chicks > stored then
			guidance.Text = "Store a chick to free a nest."
		else
			guidance.Text = "You escaped! Find your open nest."
		end
	elseif typeof(caughtAt) == "number" and now - caughtAt < 4 then
		guidance.Text = "Caught! Your egg returned to its spawn."
		guidance.TextColor3 = danger
	elseif typeof(returnedAt) == "number" and now - returnedAt < 4 then
		guidance.Text = "Egg recovered. Incubation resumed."
	elseif player:GetAttribute("PendingEggDelivery") == true then
		guidance.Text = "Saving your stolen egg…"
	elseif hatchAt then
		guidance.Text = ("Next hatch in %ds"):format(math.max(0, math.ceil(hatchAt - now)))
		if firstHatch then
			objective = incubatingNest
			objectiveTitle = "Hatching nest"
			showNear = true
		end
	elseif player:GetAttribute("NestsFull") == true then
		guidance.Text = if chicks > stored then "Nests full. Store a chick to hatch again." else "All three nests are occupied."
	else
		local meadowEgg = ObjectiveGuide.findPart(map, "Wild Meadow Egg")
		local caveEgg = ObjectiveGuide.findPart(map, "Wild Cavern Egg")
		local egg = meadowEgg or caveEgg
		local eggName = if egg then egg:GetAttribute("EggName") else nil
		local title = if typeof(eggName) == "string" then eggName else "Meadow Egg"
		if firstHatch then
			objective = egg
			objectiveTitle = title
		end
		if meadowEgg and caveEgg and not firstHatch then
			guidance.Text = "Find eggs in the Meadow or Cavern."
		elseif egg then
			guidance.Text = ("Grab the %s."):format(title)
		else
			guidance.Text = "Waiting for a wild egg…"
		end
	end
	showObjective(root, objective, objectiveTitle, showNear)
	if not showedOfflineEarnings and typeof(offlineEarnings) == "number" and offlineEarnings > 0 then
		showedOfflineEarnings = true
		feedback.Text = ("Earned offline: +$%d"):format(offlineEarnings)
		feedbackUntil = os.clock() + 6
	end
	if os.clock() >= feedbackUntil then
		feedback.Text = ""
	end
	task.wait(0.2)
end
