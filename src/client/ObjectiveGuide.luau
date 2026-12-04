--!strict
local ObjectiveGuide = {}

local accent = Color3.fromRGB(145, 226, 245)
local MAX_DISTANCE = 160

function ObjectiveGuide.findPart(parent: Instance?, name: string): BasePart?
	local child = if parent then parent:FindFirstChild(name) else nil
	return if child and child:IsA("BasePart") then child else nil
end

function ObjectiveGuide.findNests(base: Instance?, from: Vector3?): (BasePart?, BasePart?, number?)
	local closest: BasePart? = nil
	local closestDistance = math.huge
	local nextHatch: BasePart? = nil
	local nextDeadline = math.huge
	if base then
		for _, child in base:GetChildren() do
			if child:IsA("BasePart") then
				if child:GetAttribute("NestFree") == true then
					local distance = if from then (child.Position - from).Magnitude else 0
					if distance < closestDistance then
						closest = child
						closestDistance = distance
					end
				end
				local deadline = child:GetAttribute("HatchAt")
				if typeof(deadline) == "number" and deadline < nextDeadline then
					nextHatch = child
					nextDeadline = deadline
				end
			end
		end
	end
	return closest, nextHatch, if nextHatch then nextDeadline else nil
end

local function attach(part: BasePart, current: Attachment?, name: string): Attachment
	if current and current.Parent == part then
		return current
	end
	if current then
		current:Destroy()
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.Parent = part
	return attachment
end

function ObjectiveGuide.create(hud: ScreenGui, playerGui: Instance)
	local marker = Instance.new("BillboardGui")
	marker.Name = "ObjectiveMarker"
	marker.ResetOnSpawn = false
	marker.Size = UDim2.fromOffset(146, 28)
	marker.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
	marker.MaxDistance = MAX_DISTANCE
	marker.AlwaysOnTop = true
	marker.Enabled = false
	marker.Parent = playerGui

	local label = Instance.new("TextLabel")
	label.Name = "Objective"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(25, 34, 44)
	label.TextColor3 = accent
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.Parent = marker
	local corners = Instance.new("UICorner")
	corners.CornerRadius = UDim.new(0, 6)
	corners.Parent = label

	local beam = Instance.new("Beam")
	beam.Name = "ObjectiveRoute"
	beam.Width0 = 0.27
	beam.Width1 = 0.27
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(accent)
	beam.Transparency = NumberSequence.new(0.32)
	beam.LightEmission = 0.7
	beam.Enabled = false
	beam.Parent = workspace

	local origin: Attachment? = nil
	local destination: Attachment? = nil
	hud.Destroying:Once(function()
		beam:Destroy()
		marker:Destroy()
		if origin then
			origin:Destroy()
		end
		if destination then
			destination:Destroy()
		end
	end)

	return function(root: BasePart?, target: BasePart?, title: string, keepNear: boolean?)
		if not root or not target then
			marker.Enabled = false
			beam.Enabled = false
			return
		end

		local startAttachment = attach(root, origin, "ObjectiveStart")
		local endAttachment = attach(target, destination, "ObjectiveEnd")
		origin = startAttachment
		destination = endAttachment
		startAttachment.Position = Vector3.new(0, -2.25, 0)
		beam.Attachment0 = startAttachment
		beam.Attachment1 = endAttachment
		marker.Adornee = endAttachment

		local x = 0
		if target.Name == "Safe Zone Line" or target.Name == "Cavern Safe Zone Line" then
			local edge = target.Size.X / 2 - 2
			x = math.clamp(target.CFrame:PointToObjectSpace(root.Position).X, -edge, edge)
		end
		endAttachment.Position = Vector3.new(x, target.Size.Y / 2 + 0.2, 0)

		local distance = (root.Position - endAttachment.WorldPosition).Magnitude
		local showRoute = distance > 10 and distance <= MAX_DISTANCE
		beam.Enabled = showRoute
		marker.Enabled = showRoute or (keepNear == true and distance <= MAX_DISTANCE)
		label.Text = title
	end
end

return ObjectiveGuide
