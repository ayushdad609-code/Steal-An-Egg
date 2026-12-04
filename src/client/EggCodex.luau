--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local EggCatalog = require(ReplicatedStorage:WaitForChild("GameShared"):WaitForChild("EggCatalog"))

local EggCodex = {}
local BACK_ACTION = "CloseEggCodex"
local white = Color3.fromRGB(240, 245, 250)
local muted = Color3.fromRGB(188, 202, 214)
local accent = Color3.fromRGB(145, 226, 245)
local slate = Color3.fromRGB(25, 34, 44)

local function round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function button(parent: Instance, name: string, title: string, width: number): TextButton
	local control = Instance.new("TextButton")
	control.Name = name
	control.Text = title
	control.Size = UDim2.fromOffset(width, 44)
	control.BackgroundColor3 = Color3.fromRGB(40, 65, 77)
	control.TextColor3 = accent
	control.TextSize = 15
	control.Font = Enum.Font.GothamBold
	control.Selectable = true
	round(control, 8)
	control.Parent = parent
	return control
end

local function label(parent: Instance, name: string, y: number, height: number, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Position = UDim2.fromOffset(12, y)
	text.Size = UDim2.new(1, -24, 0, height)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamMedium
	text.TextColor3 = white
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextSize = size
	text.Text = ""
	text.Parent = parent
	return text
end

function EggCodex.bind(hud: ScreenGui, player: Player): TextButton
	local openButton = button(hud, "OpenEggCodex", "Egg Codex", 112)
	local overlay = Instance.new("Frame")
	overlay.Name = "EggCodex"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(13, 19, 27)
	overlay.BackgroundTransparency = 0.24
	overlay.BorderSizePixel = 0
	overlay.Active = true
	overlay.Visible = false
	overlay.ZIndex = 2
	overlay.Parent = hud

	local panel = Instance.new("Frame")
	panel.Name = "CodexPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(1, -24, 1, -24)
	panel.BackgroundColor3 = slate
	panel.Parent = overlay
	round(panel, 12)
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(440, 454)
	bounds.Parent = panel

	local title = label(panel, "Title", 13, 28, 22)
	title.Size = UDim2.new(1, -108, 0, 28)
	title.Font = Enum.Font.GothamBold
	title.Text = "Egg Codex"
	local summary = label(panel, "DiscoveryProgress", 49, 22, 14)
	summary.TextColor3 = muted
	local closeButton = button(panel, "CloseEggCodex", "Close", 72)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -12, 0, 8)

	local list = Instance.new("ScrollingFrame")
	list.Name = "EggEntries"
	list.Position = UDim2.fromOffset(12, 78)
	list.Size = UDim2.new(1, -24, 1, -90)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = muted
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = list

	local counts: { [string]: TextLabel } = {}
	for index, definition in EggCatalog.definitions do
		local card = Instance.new("Frame")
		card.Name = definition.id
		card.LayoutOrder = index
		card.Size = UDim2.new(1, -8, 0, 116)
		card.BackgroundColor3 = Color3.fromRGB(31, 44, 55)
		card.Parent = list
		round(card, 8)
		local heading = label(card, "Egg", 8, 23, 17)
		heading.Font = Enum.Font.GothamBold
		heading.Text = definition.eggName
		local source = label(card, "PetAndBiome", 31, 30, 13)
		source.TextColor3 = muted
		source.Text = ("%s  ·  %s"):format(definition.petName, definition.biomeName)
		source.TextWrapped = true
		source.TextYAlignment = Enum.TextYAlignment.Top
		label(card, "Rewards", 65, 20, 14).Text = ("$%d hatch  ·  $%d/min  ·  %ds"):format(
			definition.hatchCash, definition.incomePerMinute, definition.hatchSeconds
		)
		counts[definition.id] = label(card, "Owned", 88, 20, 14)
	end

	local function render()
		local discovered = 0
		for _, definition in EggCatalog.definitions do
			local count = player:GetAttribute(definition.id .. "Chicks")
			local entry = counts[definition.id]
			if typeof(count) == "number" and count > 0 then
				discovered += 1
				entry.Text = ("%d owned"):format(count)
				entry.TextColor3 = accent
			else
				entry.Text = "Unhatched"
				entry.TextColor3 = muted
			end
		end
		summary.Text = ("%d of %d discovered"):format(discovered, #EggCatalog.definitions)
	end

	local function close()
		overlay.Visible = false
		openButton.Visible = true
		ContextActionService:UnbindAction(BACK_ACTION)
		if GuiService.SelectedObject == closeButton then
			GuiService.SelectedObject = openButton
		end
	end

	local connections: { RBXScriptConnection } = {}
	for _, definition in EggCatalog.definitions do
		table.insert(connections, player:GetAttributeChangedSignal(definition.id .. "Chicks"):Connect(function()
			if overlay.Visible then
				render()
			end
		end))
	end
	openButton.Activated:Connect(function()
		render()
		overlay.Visible = true
		openButton.Visible = false
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = closeButton
		end
		ContextActionService:BindAction(BACK_ACTION, function(_, state)
			if state == Enum.UserInputState.Begin then
				close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.ButtonB)
	end)
	closeButton.Activated:Connect(close)
	hud.Destroying:Once(function()
		ContextActionService:UnbindAction(BACK_ACTION)
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
	return openButton
end

return EggCodex
