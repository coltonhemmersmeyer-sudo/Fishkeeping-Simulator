-- FISHKEEPING SIMULATOR
-- FIRST-PERSON CONTROLLER + CHAIR SITTING CAMERA SUPPORT
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- This controller keeps the player's body visible and listens for
-- ChairCameraEvent from ChairSitTest.server.lua.
-- It replaces the older separate ChairCamera.client.lua effect.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

repeat task.wait() until Players.LocalPlayer.Character ~= nil

-- << Settings >> --

local CanToggleMouse = {
	allowed = true;
	activationkey = Enum.KeyCode.F;
}

local CanViewBody = true
local Sensitivity = 0.2
local Smoothness = 0.05
local FieldOfView = 90

-- << Services and player >> --

local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = Player:GetMouse()

Mouse.Icon = "http://www.roblox.com/asset/?id=569021388"

local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")

local Head = Character:WaitForChild("Head")

-- << Computer mouse hand control >> --
-- The Mouse model is decorative; MouseHandTarget is the invisible IK target
-- created beside Mouse inside Workspace > Computer Model Prototype.
local computerSetup = workspace:WaitForChild("Computer Model Prototype")
local computerChair = computerSetup:WaitForChild("Chair")
local computerSeat = computerChair:WaitForChild("Seat")
local computerMouse = computerSetup:WaitForChild("Mouse")
local mouseHandTarget = computerSetup:WaitForChild("MouseHandTarget")

assert(mouseHandTarget:IsA("BasePart"), "MouseHandTarget must be a Part.")

mouseHandTarget.Anchored = true
mouseHandTarget.CanCollide = false
mouseHandTarget.Transparency = 1

local function getMouseSurface()
	if computerMouse:IsA("Model") then
		local surfaceCFrame, surfaceSize = computerMouse:GetBoundingBox()
		if surfaceSize.Magnitude > 0.01 then
			return surfaceCFrame, surfaceSize
		end
	elseif computerMouse:IsA("BasePart") then
		return computerMouse.CFrame, computerMouse.Size
	end

	-- Fallback for a decorative model with no measurable part bounds.
	return computerMouse:GetPivot(), Vector3.new(0.5, 0.2, 0.7)
end

local mouseSurfaceCFrame, mouseSurfaceSize = getMouseSurface()
local mouseRangeX = math.max(mouseSurfaceSize.X * 0.28, 0.03)
local mouseRangeZ = math.max(mouseSurfaceSize.Z * 0.28, 0.03)
local mouseOffsetX = 0
local mouseOffsetZ = 0

local function updateMouseHandTarget()
	-- Refresh the decorative mouse's bounds so moving the model in Studio
	-- or repositioning it later does not leave the hand target behind.
	mouseSurfaceCFrame, mouseSurfaceSize = getMouseSurface()
	mouseRangeX = math.max(mouseSurfaceSize.X * 0.28, 0.03)
	mouseRangeZ = math.max(mouseSurfaceSize.Z * 0.28, 0.03)

	mouseOffsetX = math.clamp(mouseOffsetX, -mouseRangeX, mouseRangeX)
	mouseOffsetZ = math.clamp(mouseOffsetZ, -mouseRangeZ, mouseRangeZ)

	mouseHandTarget.CFrame = mouseSurfaceCFrame * CFrame.new(
		mouseOffsetX,
		mouseSurfaceSize.Y * 0.5 + 0.06,
		mouseOffsetZ
	)
end

updateMouseHandTarget()

local mouseHandIK = Instance.new("IKControl")
mouseHandIK.Name = "MouseHandFollowIK"
mouseHandIK.Type = Enum.IKControlType.Position
mouseHandIK.ChainRoot = Character:WaitForChild("RightUpperArm")
mouseHandIK.EndEffector = Character:WaitForChild("RightHand")
mouseHandIK.Target = mouseHandTarget
mouseHandIK.Weight = 1
mouseHandIK.SmoothTime = 0.08
mouseHandIK.Enabled = false
mouseHandIK.Parent = Humanoid

local wasAtComputer = false

-- << Camera motion used by the chair interaction >> --

local cameraEvent = ReplicatedStorage:WaitForChild("ChairCameraEvent")
local cameraMotion = Instance.new("Vector3Value")
cameraMotion.Name = "ChairCameraMotion"
cameraMotion.Value = Vector3.zero

local activeCameraTween

local function playSitCameraEffect()
	if activeCameraTween then
		activeCameraTween:Cancel()
		activeCameraTween = nil
	end

	cameraMotion.Value = Vector3.zero

	local liftTween = TweenService:Create(
		cameraMotion,
		TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Value = Vector3.new(0, 0.18, 0.02) }
	)

	activeCameraTween = liftTween
	liftTween:Play()
	liftTween.Completed:Wait()

	local landTween = TweenService:Create(
		cameraMotion,
		TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Value = Vector3.new(0, -0.14, 0.07) }
	)

	activeCameraTween = landTween
	landTween:Play()
	landTween.Completed:Wait()

	local settleTween = TweenService:Create(
		cameraMotion,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Value = Vector3.zero }
	)

	activeCameraTween = settleTween
	settleTween:Play()
	settleTween.Completed:Wait()

	if activeCameraTween == settleTween then
		activeCameraTween = nil
	end
end

cameraEvent.OnClientEvent:Connect(function(action)
	if action == "SitDown" then
		task.spawn(playSitCameraEffect)
	end
end)

-- << Camera variables >> --

local CamPos = Camera.CFrame.Position
local TargetCamPos = Camera.CFrame.Position

local AngleX = 0
local TargetAngleX = 0

local AngleY = 0
local TargetAngleY = 0
local seatedBaseYaw = nil
local wasSeated = false

local Running = true
local FreeMouse = false

-- << Character visibility >> --

local function UpdateCharacter()
	for _, v in pairs(Character:GetChildren()) do
		if v:IsA("BasePart") then
			if CanViewBody then
				if v.Name == "Head" then
					v.LocalTransparencyModifier = 1
					v.CanCollide = false
				end
			else
				v.LocalTransparencyModifier = 1
				v.CanCollide = false
			end
		end

		if v:IsA("Accessory") then
			local handle = v:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				handle.LocalTransparencyModifier = 1
				handle.CanCollide = false
			end
		end
	end
end

-- << Mouse movement >> --

UserInputService.InputChanged:Connect(function(InputObject)
	if InputObject.UserInputType == Enum.UserInputType.MouseMovement then
		local Delta = Vector2.new(
			InputObject.Delta.X / Sensitivity,
			InputObject.Delta.Y / Sensitivity
		) * Smoothness

		-- At the computer, mouse movement moves the hand across the mouse
		-- instead of turning the camera. Elsewhere, keep normal mouse-look.
		if Humanoid.SeatPart == computerSeat then
			mouseOffsetX = math.clamp(mouseOffsetX + InputObject.Delta.X * 0.0015, -mouseRangeX, mouseRangeX)
			mouseOffsetZ = math.clamp(mouseOffsetZ + InputObject.Delta.Y * 0.0015, -mouseRangeZ, mouseRangeZ)
			updateMouseHandTarget()
		else
			TargetAngleX = math.clamp(TargetAngleX - Delta.Y, -80, 80)

			if Humanoid.SeatPart then
				-- While seated elsewhere, allow only a small left/right camera turn.
				TargetAngleY = math.clamp(TargetAngleY - Delta.X, -30, 30)
			else
				TargetAngleY = (TargetAngleY - Delta.X) % 360
			end
		end
	end
end)

-- << Free mouse toggle >> --

UserInputService.InputBegan:Connect(function(InputObject)
	if InputObject.UserInputType == Enum.UserInputType.Keyboard
		and InputObject.KeyCode == CanToggleMouse.activationkey
		and CanToggleMouse.allowed then

		FreeMouse = not FreeMouse
	end
end)

-- << First-person camera >> --

RunService.RenderStepped:Connect(function()
	if Running then
		UpdateCharacter()

		local atComputer = Humanoid.SeatPart == computerSeat
		if atComputer and not wasAtComputer then
			mouseOffsetX = 0
			mouseOffsetZ = 0
			updateMouseHandTarget()
		end
		mouseHandIK.Enabled = atComputer
		wasAtComputer = atComputer

		local isSeated = Humanoid.SeatPart ~= nil
		if isSeated and not wasSeated then
			-- Use the character's actual seated facing as a fixed camera base.
			-- Mouse movement will rotate only the camera relative to this direction.
			local _, actualSeatedYaw, _ = HumanoidRootPart.CFrame:ToOrientation()
			seatedBaseYaw = actualSeatedYaw
			AngleY = 0
			TargetAngleY = 0
		elseif not isSeated and wasSeated then
			-- Preserve the final view direction when standing up.
			local finalYaw = ((seatedBaseYaw or 0) + AngleY) % 360
			AngleY = finalYaw
			TargetAngleY = finalYaw
			seatedBaseYaw = nil
		end
		wasSeated = isSeated

		CamPos = CamPos + (TargetCamPos - CamPos) * 0.28
		AngleX = AngleX + (TargetAngleX - AngleX) * 0.35

		local Distance = TargetAngleY - AngleY
		Distance = math.abs(Distance) > 180
			and Distance - (Distance / math.abs(Distance)) * 360
			or Distance

		AngleY = (AngleY + Distance * 0.35) % 360

		Camera.CameraType = Enum.CameraType.Scriptable

		local baseCameraCFrame =
			CFrame.new(Head.Position)
			* CFrame.Angles(0, math.rad((seatedBaseYaw or 0) + AngleY), 0)
			* CFrame.Angles(math.rad(AngleX), 0, 0)
			* CFrame.new(0, 0.8, 0)

		-- Apply the chair lift/dip AFTER building the normal first-person view.
		Camera.CFrame = baseCameraCFrame * CFrame.new(cameraMotion.Value)
		Camera.Focus = CFrame.new(Camera.CFrame.Position + Camera.CFrame.LookVector * 12)

		-- Do not fight Roblox's seat weld by rotating the character root
		-- while the player is actually seated.
		if not Humanoid.SeatPart then
			HumanoidRootPart.CFrame =
				CFrame.new(HumanoidRootPart.Position)
				* CFrame.Angles(0, math.rad(AngleY), 0)
		end

		Humanoid.AutoRotate = false
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		Humanoid.AutoRotate = true
	end

	if FreeMouse or not CanToggleMouse.allowed then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end

	Camera.FieldOfView = FieldOfView
end)
