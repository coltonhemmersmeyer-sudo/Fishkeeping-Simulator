-- FISHKEEPING SIMULATOR
-- BUCKET CARRY HANDS + WALKING WATER SLOSH
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts
-- as BucketWater.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local carryRemote = ReplicatedStorage:WaitForChild("BucketWaterEvent")

local activeBucket = nil
local activeBettaBag = false
local shownPrompt = nil
local promptGui = nil
local promptFill = nil
local promptActionLabel = nil
local promptStart = 0
local promptDuration = 0.5
local bettaRemote = ReplicatedStorage:WaitForChild("BettaFishCarryEvent")
local activeIK = {}
local activeTargets = {}
local currentPitch = 0
local currentRoll = 0
local pitchVelocity = 0
local rollVelocity = 0
local previousLocalVelocity = nil

local CARRY_WATER_MAX_HEIGHT = 0.94
local CARRY_WATER_DIAMETER = 0.72

local hintGui = Instance.new("ScreenGui")
hintGui.Name = "BucketCarryHint"
hintGui.ResetOnSpawn = false
hintGui.Enabled = false
hintGui.Parent = player:WaitForChild("PlayerGui")

local hint = Instance.new("TextLabel")
hint.Name = "DropHint"
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 0.93, 0)
hint.Size = UDim2.fromOffset(230, 30)
hint.BackgroundColor3 = Color3.fromRGB(18, 28, 36)
hint.BackgroundTransparency = 0.2
hint.BorderSizePixel = 0
hint.Font = Enum.Font.GothamSemibold
hint.Text = "Q  ·  Set bucket down"
hint.TextColor3 = Color3.fromRGB(238, 246, 250)
hint.TextSize = 14
hint.Parent = hintGui

local hintCorner = Instance.new("UICorner")
hintCorner.CornerRadius = UDim.new(0, 7)
hintCorner.Parent = hint

local function clearIK()
	for _, ik in ipairs(activeIK) do
		if ik and ik.Parent then
			ik:Destroy()
		end
	end
	for _, target in ipairs(activeTargets) do
		if target and target.Parent then
			target:Destroy()
		end
	end
	table.clear(activeIK)
	table.clear(activeTargets)
end

local function addHandIK(character, humanoid, side, bucketRoot, localPosition)
	local upperArm = character:FindFirstChild(side .. "UpperArm")
	local hand = character:FindFirstChild(side .. "Hand")
	if not upperArm or not hand then
		return
	end

	local target = Instance.new("Attachment")
	target.Name = "Bucket" .. side .. "HandTarget"
	target.Position = localPosition
	target.Parent = bucketRoot
	table.insert(activeTargets, target)

	local ik = Instance.new("IKControl")
	ik.Name = "Bucket" .. side .. "HandIK"
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = upperArm
	ik.EndEffector = hand
	ik.Target = target
	ik.Weight = 1
	ik.SmoothTime = 0.15
	ik.Enabled = true
	ik.Parent = humanoid
	table.insert(activeIK, ik)
end

local function beginCarry(bucketModel)
	clearIK()
	activeBucket = bucketModel
	currentPitch = 0
	currentRoll = 0
	pitchVelocity = 0
	rollVelocity = 0
	previousLocalVelocity = nil

	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid")
	local bucketRoot = bucketModel:WaitForChild("BucketRoot", 5)
	if not bucketRoot then
		activeBucket = nil
		return
	end

	-- Both hands hold the sides of the bucket handle.
	addHandIK(character, humanoid, "Left", bucketRoot, Vector3.new(-0.40, 0.82, 0))
	addHandIK(character, humanoid, "Right", bucketRoot, Vector3.new(0.40, 0.82, 0))

	hint.Text = "Q  ·  Set bucket down"
	hintGui.Enabled = true
end

local function endCarry()
	activeBucket = nil
	clearIK()
	hintGui.Enabled = false
end

bettaRemote.OnClientEvent:Connect(function(action)
	if action == "BettaCarryStart" then
		activeBettaBag = true
		if shownPrompt and shownPrompt.Name == "PourWaterPrompt" and promptActionLabel then
			promptActionLabel.Text = "Add fish"
		end
		hint.Text = "Q  ·  Set fish down"
		hintGui.Enabled = true
	elseif action == "BettaCarryEnd" then
		activeBettaBag = false
		if shownPrompt and shownPrompt.Name == "PourWaterPrompt" and promptActionLabel then
			promptActionLabel.Text = "Refill tank"
		end
		if not activeBucket then hintGui.Enabled = false end
	end
end)

carryRemote.OnClientEvent:Connect(function(action, bucketModel)
	if action == "BucketCarryStart" then
		beginCarry(bucketModel)
	elseif action == "BucketCarryEnd" then
		endCarry()
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or UserInputService:GetFocusedTextBox() then
		return
	end

	if input.KeyCode == Enum.KeyCode.Q and activeBucket then
		carryRemote:FireServer("DropBucket")
	elseif input.KeyCode == Enum.KeyCode.Q and activeBettaBag then
		bettaRemote:FireServer("DropBetta")
	end
end)

RunService.RenderStepped:Connect(function(deltaTime)
	if not activeBucket or not activeBucket.Parent then
		return
	end

	local bucketRoot = activeBucket:FindFirstChild("BucketRoot")
	local waterPart = activeBucket:FindFirstChild("BucketWater")
	local waterWeld = bucketRoot and bucketRoot:FindFirstChild("BucketWaterWeld")
	local character = player.Character
	local humanoidRoot = character and character:FindFirstChild("HumanoidRootPart")

	if not bucketRoot or not waterPart or not waterWeld or not humanoidRoot then
		return
	end

	local amount = activeBucket:GetAttribute("WaterGallons") or 0
	local capacity = activeBucket:GetAttribute("CapacityGallons") or 2
	local fillRatio = math.clamp(amount / capacity, 0, 1)

	local waterHeight = math.max(0.02, CARRY_WATER_MAX_HEIGHT * fillRatio)
	waterPart.Size = Vector3.new(waterHeight, CARRY_WATER_DIAMETER, CARRY_WATER_DIAMETER)
	waterPart.Transparency = fillRatio <= 0.005 and 1 or 0.30

	-- Water reacts to acceleration, not constant walking speed.
	-- This makes it slosh when the player starts, stops, or changes direction,
	-- then settle instead of remaining tilted behind the moving bucket.
	local dt = math.max(deltaTime, 1 / 240)
	local localVelocity = bucketRoot.CFrame:VectorToObjectSpace(humanoidRoot.AssemblyLinearVelocity)
	local localAcceleration = Vector3.zero

	if previousLocalVelocity then
		localAcceleration = (localVelocity - previousLocalVelocity) / dt
	end
	previousLocalVelocity = localVelocity

	local targetPitch = math.clamp(-localAcceleration.Z * 0.004, -0.22, 0.22)
	local targetRoll = math.clamp(localAcceleration.X * 0.004, -0.22, 0.22)

	if fillRatio > 0.02 then
		-- A damped spring gives the water a short, natural overshoot after
		-- acceleration changes without making it trail during steady walking.
		local springStrength = 75
		local damping = 16

		pitchVelocity += (targetPitch - currentPitch) * springStrength * dt
		rollVelocity += (targetRoll - currentRoll) * springStrength * dt
		pitchVelocity *= math.exp(-damping * dt)
		rollVelocity *= math.exp(-damping * dt)

		currentPitch += pitchVelocity * dt
		currentRoll += rollVelocity * dt
	else
		currentPitch = 0
		currentRoll = 0
		pitchVelocity = 0
		rollVelocity = 0
	end

	local centerY = -0.56 + waterHeight * 0.5
	waterWeld.C0 =
		CFrame.new(0, centerY, 0)
		* CFrame.Angles(currentPitch, 0, currentRoll)
		* CFrame.Angles(0, 0, math.rad(90))
end)

player.CharacterAdded:Connect(function()
	endCarry()
end)


-- Custom interaction card with a visible hold-progress bar.
local function hidePrompt()
	if promptGui then promptGui:Destroy() promptGui = nil end
	shownPrompt = nil
	promptFill = nil
	promptActionLabel = nil
end

local function getPromptAction(prompt)
	if prompt.Name == "PourWaterPrompt" then
		return (activeBettaBag or player:GetAttribute("HoldingBettaBag") == true) and "Add fish" or "Refill tank"
	end
	return prompt.ActionText
end

player:GetAttributeChangedSignal("HoldingBettaBag"):Connect(function()
	if shownPrompt and shownPrompt.Name == "PourWaterPrompt" and promptActionLabel then
		promptActionLabel.Text = getPromptAction(shownPrompt)
	end
end)

ProximityPromptService.PromptShown:Connect(function(prompt)
	hidePrompt()
	shownPrompt = prompt
	prompt.Style = Enum.ProximityPromptStyle.Custom
	local displayedAction = getPromptAction(prompt)
	if prompt.Name == "PourWaterPrompt" then prompt.ActionText = displayedAction end
	promptDuration = math.max(prompt.HoldDuration, 0.01)
	promptStart = 0

	local gui = Instance.new("ScreenGui")
	gui.Name = "InteractionPromptUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	promptGui = gui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 0.82, 0)
	panel.Size = UDim2.fromOffset(320, 82)
	panel.BackgroundColor3 = Color3.fromRGB(19, 29, 38)
	panel.BackgroundTransparency = 0.06
	panel.BorderSizePixel = 0
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(116, 160, 181)
	stroke.Transparency = 0.4
	stroke.Thickness = 1
	stroke.Parent = panel

	local key = Instance.new("TextLabel")
	key.Size = UDim2.fromOffset(50, 50)
	key.Position = UDim2.fromOffset(14, 12)
	key.BackgroundColor3 = Color3.fromRGB(48, 68, 81)
	key.BorderSizePixel = 0
	key.Font = Enum.Font.GothamBold
	key.Text = prompt.KeyboardKeyCode.Name
	key.TextSize = 23
	key.TextColor3 = Color3.fromRGB(245, 250, 255)
	key.Parent = panel
	Instance.new("UICorner", key).CornerRadius = UDim.new(0, 8)

	local action = Instance.new("TextLabel")
	action.BackgroundTransparency = 1
	action.Position = UDim2.fromOffset(78, 11)
	action.Size = UDim2.new(1, -92, 0, 30)
	action.Font = Enum.Font.GothamSemibold
	action.Text = displayedAction
	promptActionLabel = action
	action.TextSize = 18
	action.TextXAlignment = Enum.TextXAlignment.Left
	action.TextColor3 = Color3.fromRGB(245, 250, 255)
	action.Parent = panel

	local object = Instance.new("TextLabel")
	object.BackgroundTransparency = 1
	object.Position = UDim2.fromOffset(78, 40)
	object.Size = UDim2.new(1, -92, 0, 18)
	object.Font = Enum.Font.Gotham
	object.Text = prompt.ObjectText
	object.TextSize = 12
	object.TextXAlignment = Enum.TextXAlignment.Left
	object.TextColor3 = Color3.fromRGB(166, 190, 202)
	object.Parent = panel

	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(14, 70)
	track.Size = UDim2.new(1, -28, 0, 4)
	track.BackgroundColor3 = Color3.fromRGB(58, 75, 85)
	track.BorderSizePixel = 0
	track.Parent = panel
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	promptFill = Instance.new("Frame")
	promptFill.Size = UDim2.fromScale(0, 1)
	promptFill.BackgroundColor3 = Color3.fromRGB(93, 195, 220)
	promptFill.BorderSizePixel = 0
	promptFill.Parent = track
	Instance.new("UICorner", promptFill).CornerRadius = UDim.new(1, 0)
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	if shownPrompt == prompt then hidePrompt() end
end)

RunService.RenderStepped:Connect(function()
	if not shownPrompt or not promptFill or not promptFill.Parent then return end
	if UserInputService:IsKeyDown(shownPrompt.KeyboardKeyCode) then
		if promptStart == 0 then promptStart = os.clock() end
		promptFill.Size = UDim2.fromScale(math.clamp((os.clock() - promptStart) / promptDuration, 0, 1), 1)
	else
		promptStart = 0
		promptFill.Size = UDim2.fromScale(0, 1)
	end
end)
