-- FISHKEEPING SIMULATOR
-- R15 PACKAGE PICKUP, CARRY, PLACE, AND UNBOX POSES
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- The server owns the package, prompts, and product spawning. This client script
-- only poses the player's arms using IK while the package is handled.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local carryRemote = ReplicatedStorage:WaitForChild("PackageCarryEvent")

local activeIK = {}
local activeTargets = {}
local heldCamera = nil
local cameraAiming = false

local hintGui = Instance.new("ScreenGui")
hintGui.Name = "CameraCarryHint"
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
hint.Text = "Q  ·  Set camera down"
hint.TextColor3 = Color3.fromRGB(238, 246, 250)
hint.TextSize = 14
hint.Parent = hintGui

local hintCorner = Instance.new("UICorner")
hintCorner.CornerRadius = UDim.new(0, 7)
hintCorner.Parent = hint

local function clearIK()
	for _, ik in ipairs(activeIK) do
		if ik and ik.Parent then ik:Destroy() end
	end
	for _, target in ipairs(activeTargets) do
		if target and target.Parent then target:Destroy() end
	end
	table.clear(activeIK)
	table.clear(activeTargets)
end

local function addHandIK(character, humanoid, side, targetPart, localPosition, name)
	local upperArm = character:FindFirstChild(side .. "UpperArm")
	local hand = character:FindFirstChild(side .. "Hand")
	if not upperArm or not hand or not targetPart then return end

	local attachment = Instance.new("Attachment")
	attachment.Name = name .. "Target"
	attachment.Position = localPosition
	attachment.Parent = targetPart
	table.insert(activeTargets, attachment)

	local ik = Instance.new("IKControl")
	ik.Name = name
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = upperArm
	ik.EndEffector = hand
	ik.Target = attachment
	ik.Weight = 1
	ik.SmoothTime = (name == "CameraCarryLeftIK" or name == "CameraCarryRightIK") and 0 or 0.12
	ik.Enabled = true
	ik.Parent = humanoid
	table.insert(activeIK, ik)
end

local function getCharacter()
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid")
	return character, humanoid
end


local function startCameraHold(cameraModel)
	clearIK()
	if not cameraModel or not cameraModel:IsA("Model") then return end
	local primary = cameraModel.PrimaryPart or cameraModel:FindFirstChildWhichIsA("BasePart", true)
	if not primary then return end

	local character, humanoid = getCharacter()
	local boundsCFrame, boundsSize = cameraModel:GetBoundingBox()
	-- Grip the left and right outer edges of the camera body.
	local leftWorld = boundsCFrame:PointToWorldSpace(Vector3.new(-boundsSize.X * 0.43, -boundsSize.Y * 0.08, 0))
	local rightWorld = boundsCFrame:PointToWorldSpace(Vector3.new(boundsSize.X * 0.43, -boundsSize.Y * 0.08, 0))
	local leftGrip = primary.CFrame:PointToObjectSpace(leftWorld)
	local rightGrip = primary.CFrame:PointToObjectSpace(rightWorld)

	addHandIK(character, humanoid, "Left", primary, leftGrip, "CameraCarryLeftIK")
	addHandIK(character, humanoid, "Right", primary, rightGrip, "CameraCarryRightIK")
	heldCamera = cameraModel
	cameraAiming = false
	hintGui.Enabled = true
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not heldCamera then return end

	if input.KeyCode == Enum.KeyCode.Q then
		if not gameProcessed and not UserInputService:GetFocusedTextBox() then
			carryRemote:FireServer("CameraDrop")
		end
		return
	end

	if gameProcessed or UserInputService:GetFocusedTextBox() then return end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		cameraAiming = true
		carryRemote:FireServer("CameraAim", heldCamera, true)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if not heldCamera then return end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		cameraAiming = false
		carryRemote:FireServer("CameraAim", heldCamera, false)
	end
end)

local function getGripPositions(box, primary)
	-- Use the full model bounds so the hands land on the visible package,
	-- even when its PrimaryPart is smaller than the overall box.
	local boundsCFrame, boundsSize = box:GetBoundingBox()
	local leftWorld = boundsCFrame:PointToWorldSpace(Vector3.new(
		-boundsSize.X * 0.32, 0, boundsSize.Z * 0.52
	))
	local rightWorld = boundsCFrame:PointToWorldSpace(Vector3.new(
		boundsSize.X * 0.32, 0, boundsSize.Z * 0.52
	))
	return primary.CFrame:PointToObjectSpace(leftWorld),
		primary.CFrame:PointToObjectSpace(rightWorld)
end

carryRemote.OnClientEvent:Connect(function(action, box)
	if action == "PickupBegin" then
		clearIK()
		if not box or not box:IsA("Model") then return end
		local primary = box.PrimaryPart or box:FindFirstChildWhichIsA("BasePart", true)
		if not primary then return end
		local character, humanoid = getCharacter()
		addHandIK(character, humanoid, "Right", primary, Vector3.new(0, 0.2, 0), "PackagePickupRightIK")
		addHandIK(character, humanoid, "Left", primary, Vector3.new(-0.25, 0.1, 0), "PackagePickupLeftIK")

	elseif action == "CarryStart" then
		clearIK()
		if not box or not box:IsA("Model") then return end
		local primary = box.PrimaryPart or box:FindFirstChildWhichIsA("BasePart", true)
		if not primary then return end
		local character, humanoid = getCharacter()
		-- Both hands grip the front of the package while it is held against the torso.
		local leftGrip, rightGrip = getGripPositions(box, primary)
		addHandIK(character, humanoid, "Left", primary, leftGrip, "PackageCarryLeftIK")
		addHandIK(character, humanoid, "Right", primary, rightGrip, "PackageCarryRightIK")

	elseif action == "PlaceBegin" then
		clearIK()
		if not box or not box:IsA("Model") then return end
		local primary = box.PrimaryPart or box:FindFirstChildWhichIsA("BasePart", true)
		if not primary then return end
		local character, humanoid = getCharacter()
		local leftGrip, rightGrip = getGripPositions(box, primary)
		addHandIK(character, humanoid, "Right", primary, rightGrip, "PackagePlaceRightIK")
		addHandIK(character, humanoid, "Left", primary, leftGrip, "PackagePlaceLeftIK")


	elseif action == "CameraCarryStart" then
		startCameraHold(box)

	elseif action == "CameraCarryEnd" then
		heldCamera = nil
		cameraAiming = false
		hintGui.Enabled = false
		clearIK()

	elseif action == "Placed" then
		clearIK()

	elseif action == "UnboxBegin" then
		clearIK()
		if not box or not box:IsA("Model") then return end
		local primary = box.PrimaryPart or box:FindFirstChildWhichIsA("BasePart", true)
		if not primary then return end
		local character, humanoid = getCharacter()
		addHandIK(character, humanoid, "Right", primary, Vector3.new(0.15, 0.25, 0), "PackageUnboxRightIK")
		addHandIK(character, humanoid, "Left", primary, Vector3.new(-0.15, 0.25, 0), "PackageUnboxLeftIK")

	elseif action == "Unboxed" or action == "UnboxFailed" then
		clearIK()
	end
end)

player.CharacterAdded:Connect(function()
	heldCamera = nil
	cameraAiming = false
	hintGui.Enabled = false
	clearIK()
end)
