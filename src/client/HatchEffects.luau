--!strict
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local HatchEffects = {}
local TAG = "MeadowChickHatch"
local SHELL = Color3.fromRGB(255, 241, 195)
local YOLK = Color3.fromRGB(255, 208, 110)
local fragmentTween = TweenInfo.new(0.54, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local hopTween = TweenInfo.new(0.48, Enum.EasingStyle.Linear)

local function burst(position: Vector3)
	for index = 1, 7 do
		local angle = (index - 1) * math.pi * 2 / 7
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local fragment = Instance.new("WedgePart")
		fragment.Name = "Eggshell"
		fragment.Color = if index % 2 == 0 then SHELL else YOLK
		fragment.Size = Vector3.new(0.27, 0.38, 0.39)
		fragment.Anchored = true
		fragment.CanCollide = false
		fragment.CanTouch = false
		fragment.CanQuery = false
		fragment.CastShadow = false
		fragment.CFrame = CFrame.new(position + direction * 0.7) * CFrame.Angles(angle, 0, angle)
		fragment.Parent = workspace
		local destination = position + direction * (2.6 + (index % 3) * 0.25) + Vector3.new(0, 1.1, 0)
		local tween = TweenService:Create(fragment, fragmentTween, {
			CFrame = CFrame.new(destination) * CFrame.Angles(angle + 1.8, angle, 2),
			Transparency = 1,
		})
		tween.Completed:Once(function()
			tween:Destroy()
			fragment:Destroy()
		end)
		tween:Play()
	end
end

local function hop(chick: Model)
	local rest = chick:GetPivot()
	local phase = Instance.new("NumberValue")
	local tween = TweenService:Create(phase, hopTween, { Value = 1 })
	phase.Changed:Connect(function(value)
		if chick.Parent then
			local height = 3.8 * value * (1 - value)
			chick:PivotTo(rest + Vector3.new(0, height, 0))
		end
	end)
	tween.Completed:Once(function()
		if chick.Parent then
			chick:PivotTo(rest)
		end
		phase:Destroy()
		tween:Destroy()
	end)
	tween:Play()
end

function HatchEffects.bind(hud: ScreenGui)
	local seen = setmetatable({} :: { [Instance]: boolean }, { __mode = "k" })
	local function onChick(instance: Instance)
		if seen[instance] or GuiService.ReducedMotionEnabled or not instance:IsA("Model") then
			return
		end
		local camera = workspace.CurrentCamera
		local body = instance.PrimaryPart
		local hatchedAt = instance:GetAttribute("HatchedAt")
		local now = workspace:GetServerTimeNow()
		if not camera or not body or typeof(hatchedAt) ~= "number" or math.abs(now - hatchedAt) > 2
			or (camera.CFrame.Position - body.Position).Magnitude > 70 then
			return
		end
		seen[instance] = true
		burst(body.Position)
		hop(instance)
	end

	local connection = CollectionService:GetInstanceAddedSignal(TAG):Connect(onChick)
	hud.Destroying:Once(function()
		connection:Disconnect()
	end)
	for _, chick in CollectionService:GetTagged(TAG) do
		onChick(chick)
	end
end

return HatchEffects
