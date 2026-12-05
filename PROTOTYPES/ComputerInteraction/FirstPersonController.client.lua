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

-- << Computer seat reference >> --
-- The separate ComputerMouseHand.client.lua script owns the mouse-hand IK.
local computerSetup = workspace:WaitForChild("Computer Model Prototype")
local computerChair = computerSetup:WaitForChild("Chair")
local computerSeat = computerChair:WaitForChild("Seat")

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

		-- At this computer the camera stays fixed on the monitor.
		-- ComputerMouseHand.client.lua independently uses the same physical
		-- mouse movement to move the right hand across the mouse prop.
		if Humanoid.SeatPart == computerSeat then
			-- Ignore all mouse-look input at the computer. Mouse movement is
			-- reserved for the separate computer-hand controller.
			return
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

		local isSeated = Humanoid.SeatPart ~= nil
		if isSeated and not wasSeated then
			-- When sitting at the computer, initially face the monitor rather
			-- than inheriting whatever direction the player was looking before.
			local baseFacing = HumanoidRootPart.CFrame
			if Humanoid.SeatPart == computerSeat then
				local monitor = computerSetup:FindFirstChild("Computer")
				if monitor then
					local monitorPosition
					if monitor:IsA("Model") then
						monitorPosition = monitor:GetPivot().Position
					elseif monitor:IsA("BasePart") then
						monitorPosition = monitor.Position
					end
					if monitorPosition then
						local flatTarget = Vector3.new(monitorPosition.X, HumanoidRootPart.Position.Y, monitorPosition.Z)
						if (flatTarget - HumanoidRootPart.Position).Magnitude > 0.05 then
							baseFacing = CFrame.lookAt(HumanoidRootPart.Position, flatTarget)
						end
					end
				end
			end
			local _, actualSeatedYaw, _ = baseFacing:ToOrientation()
			seatedBaseYaw = actualSeatedYaw
			AngleX = 0
			TargetAngleX = 0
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

		-- Hard-lock both pitch values while using the computer so no
		-- leftover or incoming mouse-look angle can tilt the monitor view.
		if Humanoid.SeatPart == computerSeat then
			AngleX = 0
			TargetAngleX = 0
		end

		CamPos = CamPos + (TargetCamPos - CamPos) * 0.28
		AngleX = AngleX + (TargetAngleX - AngleX) * 0.35

		local Distance = TargetAngleY - AngleY
		Distance = math.abs(Distance) > 180
			and Distance - (Distance / math.abs(Distance)) * 360
			or Distance

		AngleY = (AngleY + Distance * 0.35) % 360

		Camera.CameraType = Enum.CameraType.Scriptable

		local baseCameraCFrame

		if Humanoid.SeatPart == computerSeat then
			-- Lock the seated view directly onto the monitor's screen center.
			-- The camera sits a little lower and just to the right of its
			-- normal first-person position for a more natural desk view.
			local computer = computerSetup:FindFirstChild("Computer")
			local monitorPart = nil

			if computer then
				for _, descendant in ipairs(computer:GetDescendants()) do
					if descendant:IsA("BasePart") then
						local partName = string.lower(descendant.Name)
						if partName == "monitor" or partName == "screen" or partName == "display" then
							monitorPart = descendant
							break
						end
					end
				end
			end

			local cameraPosition = Head.Position
				+ Vector3.new(0, 0.65, 0)
				+ Head.CFrame.RightVector * 0.04

			local monitorTarget
			if monitorPart then
				monitorTarget = monitorPart.Position + monitorPart.CFrame.RightVector * 0.025
			elseif computer then
				if computer:IsA("Model") then
					monitorTarget = computer:GetBoundingBox().Position
				elseif computer:IsA("BasePart") then
					monitorTarget = computer.Position
				end
			end

			if monitorTarget then
				baseCameraCFrame = CFrame.lookAt(cameraPosition, monitorTarget)
			else
				-- Fallback if the computer model has no identifiable monitor part.
				baseCameraCFrame =
					CFrame.new(cameraPosition)
					* CFrame.Angles(0, math.rad((seatedBaseYaw or 0) + AngleY), 0)
					* CFrame.Angles(math.rad(AngleX), 0, 0)
			end
		else
			baseCameraCFrame =
				CFrame.new(Head.Position)
				* CFrame.Angles(0, math.rad((seatedBaseYaw or 0) + AngleY), 0)
				* CFrame.Angles(math.rad(AngleX), 0, 0)
				* CFrame.new(0, 0.8, 0)
		end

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
