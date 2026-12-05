-- FISHKEEPING SIMULATOR
-- COMPUTER MOUSE + RIGHT HAND FOLLOW
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- The visible mouse prop follows the hand across the desk.
-- The R15 right hand follows the mouse and dips slightly on left/right click.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local setup = workspace:WaitForChild("Computer Model Prototype")
local chair = setup:WaitForChild("Chair")
local seat = chair:WaitForChild("Seat")
local mouseProp = setup:WaitForChild("Mouse")
local handTarget = setup:WaitForChild("MouseHandTarget")

assert(mouseProp:IsA("PVInstance"), "Mouse must be a Model or BasePart.")
assert(handTarget:IsA("BasePart"), "MouseHandTarget must be a Part or other BasePart.")

-- Use the mouse prop's actual position and rotation from Studio.
-- This avoids sending it to stale world coordinates if the computer is moved.
local mouseBaseCFrame = mouseProp:GetPivot()

local MAX_TRAVEL_X = 0.28
local MAX_TRAVEL_Z = 0.36
local MOVEMENT_SCALE = 0.0024
local TARGET_HEIGHT = 0.17
local CLICK_DIP = 0.045

local offsetX = 0
local offsetZ = 0
local clickAmount = 0
local clickHeld = false
local interactionReady = false
local wasAtComputer = false

local function computerPowered()
	return setup:GetAttribute("ComputerMouseReady") == true
end

local cameraEvent = ReplicatedStorage:WaitForChild("ChairCameraEvent")
cameraEvent.OnClientEvent:Connect(function(action)
	if action == "ComputerReady" and humanoid.SeatPart == seat then
		interactionReady = true
	end
end)

handTarget.Anchored = true
handTarget.CanCollide = false
handTarget.CanTouch = false
handTarget.CanQuery = false
handTarget.Transparency = 1
handTarget.Size = Vector3.new(0.15, 0.15, 0.15)

local rightUpperArm = character:WaitForChild("RightUpperArm")
local rightHand = character:WaitForChild("RightHand")

local handIK = Instance.new("IKControl")
handIK.Name = "ComputerMouseRightHandIK"
handIK.Type = Enum.IKControlType.Position
handIK.ChainRoot = rightUpperArm
handIK.EndEffector = rightHand
handIK.Target = handTarget
handIK.Weight = 1
handIK.SmoothTime = 0.02
handIK.Enabled = false
handIK.Parent = humanoid

local function updateTarget()
	local towardPlayer = Vector3.zero
	if humanoid.RootPart then
		local flatDirection = humanoid.RootPart.Position - mouseBaseCFrame.Position
		flatDirection = Vector3.new(flatDirection.X, 0, flatDirection.Z)
		if flatDirection.Magnitude > 0.001 then
			towardPlayer = flatDirection.Unit * 0.22
		end
	end

	-- Move the visible mouse prop and the hand target together.
	-- PivotTo supports both Models and individual BaseParts.
	local movedMousePivot = mouseBaseCFrame * CFrame.new(offsetX, 0, offsetZ)
	mouseProp:PivotTo(movedMousePivot)

	local targetPosition = movedMousePivot.Position + towardPlayer
	handTarget.CFrame = CFrame.new(targetPosition)
		* mouseBaseCFrame.Rotation
		* CFrame.new(0, TARGET_HEIGHT - clickAmount * CLICK_DIP, 0)
end

updateTarget()

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	if humanoid.SeatPart ~= seat or not interactionReady or not computerPowered() then
		return
	end

	offsetX = math.clamp(
		offsetX + input.Delta.X * MOVEMENT_SCALE,
		-MAX_TRAVEL_X,
		MAX_TRAVEL_X
	)
	offsetZ = math.clamp(
		offsetZ + input.Delta.Y * MOVEMENT_SCALE,
		-MAX_TRAVEL_Z,
		MAX_TRAVEL_Z
	)
	updateTarget()
end)

local function isMouseButton(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.MouseButton2
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not isMouseButton(input) then
		return
	end
	if humanoid.SeatPart == seat and interactionReady and computerPowered() then
		clickHeld = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if isMouseButton(input) then
		clickHeld = false
	end
end)

RunService.RenderStepped:Connect(function(deltaTime)
	local atComputer = humanoid.SeatPart == seat

	if not atComputer then
		interactionReady = false
		clickHeld = false
	end

	if atComputer and not wasAtComputer then
		offsetX = 0
		offsetZ = 0
		clickAmount = 0
		updateTarget()
	end

	-- Smoothly dip the hand while either mouse button is held.
	local powered = computerPowered()
	local desiredClickAmount = (atComputer and interactionReady and powered and clickHeld) and 1 or 0
	local smoothing = 1 - math.exp(-deltaTime * 22)
	clickAmount += (desiredClickAmount - clickAmount) * smoothing
	updateTarget()

	handIK.Enabled = atComputer and interactionReady and powered
	wasAtComputer = atComputer
end)
