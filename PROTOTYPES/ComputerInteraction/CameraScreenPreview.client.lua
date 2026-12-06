-- FISHKEEPING SIMULATOR
-- DIGITAL CAMERA REAR-SCREEN PREVIEW
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- This script is intentionally separate from PackageCarry.client.lua.
-- It builds a local ViewportFrame preview on the camera's rear screen.
-- Roblox ViewportFrames cannot render Workspace directly, so nearby BaseParts
-- are cloned into a private WorldModel and their transforms are kept updated.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CAMERA_MODEL_NAME = "FishCamera"
local LENS_NAME = "CameraLens"
local SCREEN_NAME = "CameraScreen"

local PREVIEW_RADIUS = 180
local MAX_PREVIEW_PARTS = 600
local FIELD_OF_VIEW = 65

local activeModel = nil
local renderConnection = nil
local previewGui = nil
local previewCamera = nil
local previewParts = {}

local function isCharacterPart(part)
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character and part:IsDescendantOf(character) then
			return true
		end
	end
	return false
end

local function cleanClone(clone)
	for _, item in ipairs(clone:GetDescendants()) do
		if item:IsA("Script")
			or item:IsA("LocalScript")
			or item:IsA("ModuleScript")
			or item:IsA("ProximityPrompt")
			or item:IsA("ClickDetector")
			or item:IsA("JointInstance")
			or item:IsA("Constraint") then
			item:Destroy()
		end
	end
end

local function stopPreview()
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end

	if previewGui then
		previewGui:Destroy()
		previewGui = nil
	end

	previewCamera = nil
	activeModel = nil
	table.clear(previewParts)
end

local function makePreview(cameraModel)
	stopPreview()

	local lens = cameraModel:FindFirstChild(LENS_NAME, true)
	local screen = cameraModel:FindFirstChild(SCREEN_NAME, true)

	if not lens or not lens:IsA("BasePart") then
		warn("Camera screen preview: CameraLens was not found.")
		return
	end

	if not screen or not screen:IsA("BasePart") then
		warn("Camera screen preview: CameraScreen was not found.")
		return
	end

	-- Reuse the SurfaceGui you already inserted into CameraScreen.
	local surface = screen:FindFirstChildOfClass("SurfaceGui")
	if not surface then
		surface = Instance.new("SurfaceGui")
		surface.Name = "CameraScreenSurface"
		surface.Parent = screen
	end

	surface.Adornee = screen
	surface.Face = Enum.NormalId.Left
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 100
	surface.LightInfluence = 0
	surface.AlwaysOnTop = false

	-- Remove only old preview contents, keeping the SurfaceGui itself.
	for _, child in ipairs(surface:GetChildren()) do
		child:Destroy()
	end

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "LiveCameraView"
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Position = UDim2.fromScale(0, 0)
	viewport.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
	viewport.BorderSizePixel = 0
	viewport.Ambient = Color3.fromRGB(190, 190, 190)
	viewport.LightColor = Color3.fromRGB(255, 255, 255)
	viewport.LightDirection = Vector3.new(-1, -1, -1)
	viewport.Parent = surface

	local world = Instance.new("WorldModel")
	world.Name = "CameraPreviewWorld"
	world.Parent = viewport

	local viewCamera = Instance.new("Camera")
	viewCamera.Name = "CameraPreviewCamera"
	viewCamera.FieldOfView = FIELD_OF_VIEW
	viewCamera.Parent = viewport
	viewport.CurrentCamera = viewCamera

	activeModel = cameraModel
	previewGui = surface
	previewCamera = viewCamera

	local origin = lens.Position
	local added = 0

	for _, source in ipairs(Workspace:GetDescendants()) do
		if added >= MAX_PREVIEW_PARTS then
			break
		end

		if source:IsA("BasePart")
			and source.Archivable
			and source.Transparency < 1
			and not source:IsDescendantOf(cameraModel)
			and not isCharacterPart(source)
			and (source.Position - origin).Magnitude <= PREVIEW_RADIUS then

			local ok, copy = pcall(function()
				return source:Clone()
			end)

			if ok and copy and copy:IsA("BasePart") then
				cleanClone(copy)
				copy.Anchored = true
				copy.CanCollide = false
				copy.Parent = world

				table.insert(previewParts, {
					source = source,
					copy = copy,
				})
				added += 1
			elseif copy then
				copy:Destroy()
			end
		end
	end

	renderConnection = RunService.RenderStepped:Connect(function()
		if not activeModel
			or not activeModel.Parent
			or not lens.Parent
			or not screen.Parent then
			stopPreview()
			return
		end

		-- CameraLens looks forward along its local -Z axis.
		viewCamera.CFrame = lens.CFrame

		for index = #previewParts, 1, -1 do
			local pair = previewParts[index]
			local source = pair.source
			local copy = pair.copy

			if not source.Parent or not copy.Parent then
				if copy.Parent then
					copy:Destroy()
				end
				table.remove(previewParts, index)
			else
				copy.CFrame = source.CFrame
				copy.Size = source.Size
				copy.Color = source.Color
				copy.Material = source.Material
				copy.Transparency = source.Transparency
				copy.Reflectance = source.Reflectance
				copy.CastShadow = source.CastShadow
			end
		end
	end)
end

local function checkForCamera(child)
	if child:IsA("Model") and child.Name == CAMERA_MODEL_NAME then
		makePreview(child)
	end
end

-- Handle a camera that is already in Workspace when this script starts.
for _, child in ipairs(Workspace:GetChildren()) do
	checkForCamera(child)
end

-- Handle the camera when it is first unboxed or reintroduced into Workspace.
Workspace.ChildAdded:Connect(checkForCamera)

Workspace.ChildRemoved:Connect(function(child)
	if child == activeModel then
		stopPreview()
	end
end)

Players.PlayerRemoving:Connect(function()
	-- The next render update also removes any character parts that disappear.
end)
