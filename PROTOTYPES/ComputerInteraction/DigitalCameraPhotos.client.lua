-- FISHKEEPING SIMULATOR
-- DIGITAL CAMERA: PHOTO CAPTURE + BASIC PHOTO JUDGING
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- Controls:
--   Hold right mouse button to aim (PackageCarry handles the physical camera pose).
--   Left-click while aiming to take a photo.
--
-- Photos use Roblox CaptureService for the image preview. The score is calculated
-- from fish framing in the 3D scene; Roblox does not expose screenshot pixels to
-- experience scripts, so this is a composition score rather than image analysis.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CaptureService = game:GetService("CaptureService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local carryRemote = ReplicatedStorage:WaitForChild("PackageCarryEvent")
local playerGui = player:WaitForChild("PlayerGui")

local heldCamera = nil
local aiming = false
local takingPhoto = false
local lastPhotoTime = 0

local PHOTO_COOLDOWN = 1.0
local MAX_SCAN_DISTANCE = 120

local function hasFishName(model)
	local name = string.lower(model.Name)
	local hints = {
		"fish", "goldfish", "ranchu", "oranda", "koi",
		"betta", "guppy", "tetra", "molly", "cory",
		"pleco", "angelfish", "danio", "barb",
	}
	for _, hint in ipairs(hints) do
		if string.find(name, hint, 1, true) then
			return true
		end
	end
	return false
end

local function isFishModel(instance)
	if not instance:IsA("Model") then
		return false
	end

	if instance:GetAttribute("IsFish") == true then
		return true
	end

	if CollectionService:HasTag(instance, "Fish") then
		return true
	end

	return hasFishName(instance)
end

local function getFishModels()
	local found = {}
	local seen = {}

	for _, tagged in ipairs(CollectionService:GetTagged("Fish")) do
		if tagged:IsA("Model") and tagged:IsDescendantOf(workspace) and not seen[tagged] then
			seen[tagged] = true
			table.insert(found, tagged)
		end
	end

	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("Model") and not seen[descendant] and isFishModel(descendant) then
			seen[descendant] = true
			table.insert(found, descendant)
		end
	end

	return found
end

local function getProjectedBounds(model, camera)
	local ok, boxCFrame, boxSize = pcall(function()
		local cframe, size = model:GetBoundingBox()
		return cframe, size
	end)

	if not ok then
		return nil
	end

	local viewport = camera.ViewportSize
	if viewport.X <= 0 or viewport.Y <= 0 then
		return nil
	end

	local minX, minY = math.huge, math.huge
	local maxX, maxY = -math.huge, -math.huge
	local frontCorners = 0

	for _, x in ipairs({-1, 1}) do
		for _, y in ipairs({-1, 1}) do
			for _, z in ipairs({-1, 1}) do
				local worldPoint = boxCFrame:PointToWorldSpace(Vector3.new(
					boxSize.X * 0.5 * x,
					boxSize.Y * 0.5 * y,
					boxSize.Z * 0.5 * z
				))

				local screenPoint = camera:WorldToViewportPoint(worldPoint)
				if screenPoint.Z > 0 then
					frontCorners += 1
					minX = math.min(minX, screenPoint.X)
					minY = math.min(minY, screenPoint.Y)
					maxX = math.max(maxX, screenPoint.X)
					maxY = math.max(maxY, screenPoint.Y)
				end
			end
		end
	end

	if frontCorners == 0 then
		return nil
	end

	-- Clip the projected bounds to the actual camera viewport.
	minX = math.clamp(minX, 0, viewport.X)
	maxX = math.clamp(maxX, 0, viewport.X)
	minY = math.clamp(minY, 0, viewport.Y)
	maxY = math.clamp(maxY, 0, viewport.Y)

	local width = math.max(0, maxX - minX)
	local height = math.max(0, maxY - minY)
	if width <= 1 or height <= 1 then
		return nil
	end

	local centerX = (minX + maxX) * 0.5
	local centerY = (minY + maxY) * 0.5
	local areaRatio = (width * height) / (viewport.X * viewport.Y)
	local centerOffsetX = (centerX - viewport.X * 0.5) / (viewport.X * 0.5)
	local centerOffsetY = (centerY - viewport.Y * 0.5) / (viewport.Y * 0.5)
	local centerError = math.sqrt(centerOffsetX * centerOffsetX + centerOffsetY * centerOffsetY)

	return {
		areaRatio = areaRatio,
		centerError = centerError,
		distance = (model:GetPivot().Position - camera.CFrame.Position).Magnitude,
	}
end

local function judgePhoto()
	local camera = workspace.CurrentCamera
	if not camera then
		return 0, "The camera view was unavailable.", nil
	end

	local bestScore = -1
	local bestFeedback = nil
	local bestName = nil

	for _, fishModel in ipairs(getFishModels()) do
		local bounds = getProjectedBounds(fishModel, camera)
		if bounds and bounds.distance <= MAX_SCAN_DISTANCE then
			-- Centering: reward placing the fish near the middle of the frame.
			local centeringScore = 30 * math.clamp(1 - (bounds.centerError / 0.8), 0, 1)

			-- Framing: reward a visible fish that is neither a tiny speck nor cropped too tightly.
			local framingScore
			if bounds.areaRatio < 0.015 then
				framingScore = 25 * math.clamp(bounds.areaRatio / 0.015, 0, 1)
			elseif bounds.areaRatio > 0.38 then
				framingScore = 25 * math.clamp(1 - ((bounds.areaRatio - 0.38) / 0.42), 0, 1)
			else
				framingScore = 25
			end

			-- Distance: the prototype favors a comfortable medium shot.
			local distanceScore = 20 * math.clamp(1 - (math.abs(bounds.distance - 16) / 28), 0, 1)

			-- A projected subject inside the viewport earns the visibility points.
			local visibilityScore = 25
			local total = math.clamp(math.floor(centeringScore + framingScore + distanceScore + visibilityScore + 0.5), 0, 100)

			if total > bestScore then
				bestScore = total
				bestName = fishModel.Name

				local notes = {}
				if bounds.centerError > 0.28 then
					table.insert(notes, "Move the fish closer to the center.")
				else
					table.insert(notes, "Good subject placement.")
				end

				if bounds.areaRatio < 0.015 then
					table.insert(notes, "Move a little closer so the fish is easier to see.")
				elseif bounds.areaRatio > 0.38 then
					table.insert(notes, "Back up slightly to avoid cropping the fish.")
				else
					table.insert(notes, "Nice framing.")
				end

				if bounds.distance > 38 then
					table.insert(notes, "The fish is a bit far away.")
				elseif bounds.distance < 5 then
					table.insert(notes, "Try taking the photo from a little farther away.")
				end

				bestFeedback = table.concat(notes, "\n")
			end
		end
	end

	if bestScore < 0 then
		return 0, "No fish was recognized in the frame. Aim at a fish and try again.", nil
	end

	return bestScore, bestFeedback, bestName
end

-- Build the review panel once. It stays disabled so it will not appear in the photo.
local reviewGui = Instance.new("ScreenGui")
reviewGui.Name = "DigitalCameraPhotoReview"
reviewGui.ResetOnSpawn = false
reviewGui.IgnoreGuiInset = true
reviewGui.DisplayOrder = 90
reviewGui.Enabled = false
reviewGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "ReviewPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(540, 430)
panel.BackgroundColor3 = Color3.fromRGB(19, 27, 35)
panel.BorderSizePixel = 0
panel.Parent = reviewGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(94, 125, 145)
panelStroke.Thickness = 1.5
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(20, 12)
title.Size = UDim2.new(1, -80, 0, 34)
title.Font = Enum.Font.GothamBold
title.Text = "PHOTO REVIEW"
title.TextColor3 = Color3.fromRGB(240, 247, 250)
title.TextSize = 21
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -14, 0, 12)
closeButton.Size = UDim2.fromOffset(34, 30)
closeButton.BackgroundColor3 = Color3.fromRGB(55, 70, 82)
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamBold
closeButton.Text = "X"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 15
closeButton.Parent = panel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 7)
closeCorner.Parent = closeButton

local photoImage = Instance.new("ImageLabel")
photoImage.Name = "CapturedPhoto"
photoImage.Position = UDim2.fromOffset(20, 56)
photoImage.Size = UDim2.new(1, -40, 0, 245)
photoImage.BackgroundColor3 = Color3.fromRGB(7, 11, 15)
photoImage.BorderSizePixel = 0
photoImage.ScaleType = Enum.ScaleType.Fit
photoImage.Parent = panel

local imageCorner = Instance.new("UICorner")
imageCorner.CornerRadius = UDim.new(0, 7)
imageCorner.Parent = photoImage

local scoreLabel = Instance.new("TextLabel")
scoreLabel.BackgroundTransparency = 1
scoreLabel.Position = UDim2.fromOffset(20, 310)
scoreLabel.Size = UDim2.new(1, -40, 0, 34)
scoreLabel.Font = Enum.Font.GothamBold
scoreLabel.Text = "0 / 100"
scoreLabel.TextColor3 = Color3.fromRGB(135, 205, 240)
scoreLabel.TextSize = 25
scoreLabel.TextXAlignment = Enum.TextXAlignment.Left
scoreLabel.Parent = panel

local feedbackLabel = Instance.new("TextLabel")
feedbackLabel.BackgroundTransparency = 1
feedbackLabel.Position = UDim2.fromOffset(20, 348)
feedbackLabel.Size = UDim2.new(1, -40, 0, 60)
feedbackLabel.Font = Enum.Font.Gotham
feedbackLabel.Text = ""
feedbackLabel.TextColor3 = Color3.fromRGB(220, 230, 236)
feedbackLabel.TextSize = 14
feedbackLabel.TextWrapped = true
feedbackLabel.TextYAlignment = Enum.TextYAlignment.Top
feedbackLabel.TextXAlignment = Enum.TextXAlignment.Left
feedbackLabel.Parent = panel

local footer = Instance.new("TextLabel")
footer.BackgroundTransparency = 1
footer.AnchorPoint = Vector2.new(1, 1)
footer.Position = UDim2.new(1, -18, 1, -8)
footer.Size = UDim2.fromOffset(210, 18)
footer.Font = Enum.Font.Gotham
footer.Text = "Temporary preview • session only"
footer.TextColor3 = Color3.fromRGB(135, 150, 160)
footer.TextSize = 10
footer.TextXAlignment = Enum.TextXAlignment.Right
footer.Parent = panel

closeButton.Activated:Connect(function()
	reviewGui.Enabled = false
end)

local function ratingName(score)
	if score >= 90 then
		return "Outstanding"
	elseif score >= 75 then
		return "Great photo"
	elseif score >= 60 then
		return "Nice photo"
	elseif score >= 40 then
		return "Needs improvement"
	elseif score > 0 then
		return "Keep practicing"
	end
	return "No fish detected"
end

local function takePhoto()
	if takingPhoto or not heldCamera or not aiming then
		return
	end

	local now = os.clock()
	if now - lastPhotoTime < PHOTO_COOLDOWN then
		return
	end

	takingPhoto = true
	lastPhotoTime = now
	reviewGui.Enabled = false

	-- Let the panel disappear for a rendered frame before capturing the screen.
	RunService.RenderStepped:Wait()

	local score, feedback, fishName = judgePhoto()
	local captureStarted = pcall(function()
		CaptureService:CaptureScreenshot(function(contentId)
			if typeof(contentId) == "string" and contentId ~= "" then
				photoImage.Image = contentId
			else
				photoImage.Image = ""
			end

			if fishName then
				scoreLabel.Text = ratingName(score) .. "  •  " .. tostring(score) .. " / 100"
				title.Text = "PHOTO REVIEW — " .. fishName
			else
				scoreLabel.Text = "No fish detected  •  0 / 100"
				title.Text = "PHOTO REVIEW"
			end

			feedbackLabel.Text = feedback
			reviewGui.Enabled = true
			takingPhoto = false
		end)
	end)

	if not captureStarted then
		title.Text = "CAMERA CAPTURE UNAVAILABLE"
		scoreLabel.Text = "Photo could not be captured"
		feedbackLabel.Text = "Roblox did not allow screenshot capture in this session. The camera and photo judging script are still active, but no preview image was returned."
		photoImage.Image = ""
		reviewGui.Enabled = true
		takingPhoto = false
	end
end

carryRemote.OnClientEvent:Connect(function(action, cameraModel)
	if action == "CameraCarryStart" then
		heldCamera = cameraModel
		aiming = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	elseif action == "CameraCarryEnd" then
		heldCamera = nil
		aiming = false
		reviewGui.Enabled = false
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or UserInputService:GetFocusedTextBox() then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton2 and heldCamera then
		aiming = true
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and heldCamera and aiming then
		takePhoto()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		aiming = false
	end
end)

player.CharacterAdded:Connect(function()
	heldCamera = nil
	aiming = false
	takingPhoto = false
	reviewGui.Enabled = false
end)
