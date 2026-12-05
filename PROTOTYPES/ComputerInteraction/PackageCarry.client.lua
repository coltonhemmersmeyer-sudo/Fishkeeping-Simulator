-- FISHKEEPING SIMULATOR
-- R15 PACKAGE PICKUP, CARRY, PLACE, AND UNBOX POSES
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- The server owns the package, prompts, and product spawning. This client script
-- only poses the player's arms using IK while the package is handled.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local carryRemote = ReplicatedStorage:WaitForChild("PackageCarryEvent")

local activeIK = {}
local activeTargets = {}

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
	ik.SmoothTime = 0.12
	ik.Enabled = true
	ik.Parent = humanoid
	table.insert(activeIK, ik)
end

local function getCharacter()
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid")
	return character, humanoid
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
		-- Right hand physically grips the package; left hand supports the opposite side.
		addHandIK(character, humanoid, "Left", primary, Vector3.new(-0.35, 0, 0), "PackageCarryLeftIK")

	elseif action == "PlaceBegin" then
		clearIK()
		if not box or not box:IsA("Model") then return end
		local primary = box.PrimaryPart or box:FindFirstChildWhichIsA("BasePart", true)
		if not primary then return end
		local character, humanoid = getCharacter()
		addHandIK(character, humanoid, "Right", primary, Vector3.new(0, 0.25, 0), "PackagePlaceRightIK")
		addHandIK(character, humanoid, "Left", primary, Vector3.new(-0.25, 0.2, 0), "PackagePlaceLeftIK")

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
	clearIK()
end)
