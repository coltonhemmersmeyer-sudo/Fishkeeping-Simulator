-- FISHKEEPING SIMULATOR
-- R15 PACKAGE PICKUP, CARRY, PLACE, AND UNBOX POSES
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- The server owns the package, prompts, and product spawning. This client script
-- only poses the player's arms using IK while the package is handled.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
-- REAR CAMERA SCREEN PREVIEW
-- ViewportFrames cannot display Workspace directly. This creates a local visual
-- copy of nearby BaseParts and follows their transforms so the rear screen shows
-- a live approximation of what CameraLens is pointing toward.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local previewGui = nil
local previewConnection = nil
local previewClones = {}
local PREVIEW_RADIUS = 220
local MAX_PREVIEW_PARTS = 1400

local function stopCameraPreview()
	if previewConnection then
		previewConnection:Disconnect()
		previewConnection = nil
	end
	if previewGui then
		previewGui:Destroy()
		previewGui = nil
	end
	table.clear(previewClones)
end

local function isPreviewExcluded(part, cameraModel)
	if not part:IsA("BasePart") then return true end
	if cameraModel and part:IsDescendantOf(cameraModel) then return true end
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if otherPlayer.Character and part:IsDescendantOf(otherPlayer.Character) then
			return true
		end
	end
	return false
end

local function removeNonVisualChildren(clone)
	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") or
			descendant:IsA("ModuleScript") or descendant:IsA("ProximityPrompt") or
			descendant:IsA("ClickDetector") or descendant:IsA("Weld") or
			descendant:IsA("WeldConstraint") or descendant:IsA("Motor6D") or
			descendant:IsA("Constraint") then
			descendant:Destroy()
		end
	end
end

local function startCameraPreview(cameraModel)
	stopCameraPreview()
	if not cameraModel then return end

	local lens = cameraModel:FindFirstChild("CameraLens", true)
	local screen = cameraModel:FindFirstChild("CameraScreen", true)
	if not lens or not lens:IsA("BasePart") then
		warn("FishCamera preview: missing BasePart named CameraLens.")
		return
	end
	if not screen or not screen:IsA("BasePart") then
		warn("FishCamera preview: missing BasePart named CameraScreen.")
		return
	end

	local surface = Instance.new("SurfaceGui")
	surface.Name = "CameraLivePreview"
	surface.Adornee = screen
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 80
	surface.LightInfluence = 0
	surface.AlwaysOnTop = true
	surface.Parent = screen
	previewGui = surface

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "LiveView"
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundColor3 = Color3.new(0, 0, 0)
	viewport.BorderSizePixel = 0
	viewport.Ambient = Color3.fromRGB(180, 180, 180)
	viewport.LightColor = Color3.fromRGB(255, 255, 255)
	viewport.LightDirection = Vector3.new(-1, -1, -1)
	viewport.Parent = surface

	local world = Instance.new("WorldModel")
	world.Name = "PreviewWorld"
	world.Parent = viewport

	local viewCamera = Instance.new("Camera")
	viewCamera.Name = "PreviewCamera"
	viewCamera.FieldOfView = 65
	viewCamera.Parent = viewport
	viewport.CurrentCamera = viewCamera

	local origin = lens.Position
	local count = 0
	for _, original in ipairs(Workspace:GetDescendants()) do
		if count >= MAX_PREVIEW_PARTS then break end
		if not isPreviewExcluded(original, cameraModel) and
			(original.Position - origin).Magnitude <= PREVIEW_RADIUS and original.Archivable then
			local ok, clone = pcall(function() return original:Clone() end)
			if ok and clone then
				removeNonVisualChildren(clone)
				clone.Anchored = true
				clone.CanCollide = false
				clone.Parent = world
				table.insert(previewClones, {source = original, copy = clone})
				count += 1
			end
		end
	end

	previewConnection = RunService.RenderStepped:Connect(function()
		if not lens.Parent or not screen.Parent or not cameraModel.Parent then
			stopCameraPreview()
			return
		end

		-- Use the lens part's world transform, so rotating the camera aims the preview.
		viewCamera.CFrame = lens.CFrame
		for i = #previewClones, 1, -1 do
			local pair = previewClones[i]
			local source = pair.source
			local copy = pair.copy
			if not source.Parent or not copy.Parent then
				if copy.Parent then copy:Destroy() end
				table.remove(previewClones, i)
			else
				copy.CFrame = source.CFrame
				copy.Size = source.Size
				copy.Color = source.Color
				copy.Material = source.Material
				copy.Transparency = source.Transparency
				copy.Reflectance = source.Reflectance
			end
		end
	end)
end


local player = Players.LocalPlayer
local carryRemote = ReplicatedStorage:WaitForChild("PackageCarryEvent")

local activeIK = {}
local activeTargets = {}
local heldCamera = nil
local cameraAiming = false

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


local function getCameraBodyBounds(cameraModel)
	-- Exclude the lens and rear display so helper parts cannot move the hand grips.
	local pivot = cameraModel:GetPivot()
	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
	local foundPart = false

	for _, part in ipairs(cameraModel:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "CameraLens" and part.Name ~= "CameraScreen" then
			foundPart = true
			local half = part.Size * 0.5
			for x = -1, 1, 2 do
				for y = -1, 1, 2 do
					for z = -1, 1, 2 do
						local corner = part.CFrame:PointToWorldSpace(Vector3.new(half.X * x, half.Y * y, half.Z * z))
						local localCorner = pivot:PointToObjectSpace(corner)
						minX, minY, minZ = math.min(minX, localCorner.X), math.min(minY, localCorner.Y), math.min(minZ, localCorner.Z)
						maxX, maxY, maxZ = math.max(maxX, localCorner.X), math.max(maxY, localCorner.Y), math.max(maxZ, localCorner.Z)
					end
				end
			end
		end
	end

	if not foundPart then return cameraModel:GetBoundingBox() end
	local size = Vector3.new(maxX - minX, maxY - minY, maxZ - minZ)
	local center = Vector3.new((minX + maxX) * 0.5, (minY + maxY) * 0.5, (minZ + maxZ) * 0.5)
	return pivot * CFrame.new(center), size
end

local function startCameraHold(cameraModel)
	clearIK()
	startCameraPreview(cameraModel)
	if not cameraModel or not cameraModel:IsA("Model") then return end
	local primary = cameraModel.PrimaryPart or cameraModel:FindFirstChildWhichIsA("BasePart", true)
	if not primary then return end

	local character, humanoid = getCharacter()
	local boundsCFrame, boundsSize = getCameraBodyBounds(cameraModel)
	-- Grip the left and right outer edges of the camera body.
	local leftWorld = boundsCFrame:PointToWorldSpace(Vector3.new(-boundsSize.X * 0.43, -boundsSize.Y * 0.08, 0))
	local rightWorld = boundsCFrame:PointToWorldSpace(Vector3.new(boundsSize.X * 0.43, -boundsSize.Y * 0.08, 0))
	local leftGrip = primary.CFrame:PointToObjectSpace(leftWorld)
	local rightGrip = primary.CFrame:PointToObjectSpace(rightWorld)

	addHandIK(character, humanoid, "Left", primary, leftGrip, "CameraCarryLeftIK")
	addHandIK(character, humanoid, "Right", primary, rightGrip, "CameraCarryRightIK")
	heldCamera = cameraModel
	cameraAiming = false
end

local eHoldToken = 0

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not heldCamera then return end
	if input.KeyCode == Enum.KeyCode.E then
		eHoldToken += 1
		local thisPress = eHoldToken
		local cameraAtPress = heldCamera
		task.delay(0.45, function()
			if thisPress == eHoldToken and heldCamera == cameraAtPress and
				UserInputService:IsKeyDown(Enum.KeyCode.E) then
				carryRemote:FireServer("CameraDrop")
			end
		end)
		return
	end
	if gameProcessed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		cameraAiming = true
		carryRemote:FireServer("CameraAim", heldCamera, true)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.E then
		eHoldToken += 1
	end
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
		stopCameraPreview()
		heldCamera = nil
		cameraAiming = false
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
	stopCameraPreview()
	heldCamera = nil
	cameraAiming = false
	clearIK()
end)
