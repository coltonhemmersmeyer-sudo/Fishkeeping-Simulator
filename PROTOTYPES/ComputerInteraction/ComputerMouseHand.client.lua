-- FISHKEEPING SIMULATOR
-- COMPUTER MOUSE HAND FOLLOW
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- This is intentionally separate from the first-person camera and chair scripts.
-- It uses the same R15 IKControl technique as the chair-pull hand reach:
-- the right hand follows a target positioned on the computer mouse.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local setup = workspace:WaitForChild("Computer Model Prototype")
local chair = setup:WaitForChild("Chair")
local seat = chair:WaitForChild("Seat")
local handTarget = setup:WaitForChild("MouseHandTarget")

assert(handTarget:IsA("BasePart"), "MouseHandTarget must be a Part or other BasePart.")

-- Mouse model pivot supplied by the user.
-- The target sits slightly above that point, on the mouse surface.
local mouseBaseCFrame =
	CFrame.new(-0.773, 3.469, -34.591)
	* CFrame.Angles(0, math.rad(180), 0)

-- Maximum travel from the center of the mouse, in its local X/Z directions.
-- These limits keep the hand on the mouse instead of following the cursor
-- across the whole desk.
local MAX_TRAVEL_X = 0.14
local MAX_TRAVEL_Z = 0.19
local MOVEMENT_SCALE = 0.0018
local TARGET_HEIGHT = 0.17

local offsetX = 0
local offsetZ = 0
local interactionReady = false
local wasAtComputer = false

-- The server sends this only after the complete chair-entry sequence,
-- including the chair's return to its normal position, has finished.
local cameraEvent = game:GetService("ReplicatedStorage"):WaitForChild("ChairCameraEvent")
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
handIK.SmoothTime = 0.08
handIK.Enabled = false
handIK.Parent = humanoid

local function updateTarget()
	-- Bring the resting hand target slightly toward the seated player.
	-- This compensates for the chair being a little farther from the desk,
	-- without moving the mouse prop or changing the cursor travel limits.
	local towardPlayer = Vector3.zero
	if humanoid.RootPart then
		local flatDirection = humanoid.RootPart.Position - mouseBaseCFrame.Position
		flatDirection = Vector3.new(flatDirection.X, 0, flatDirection.Z)
		if flatDirection.Magnitude > 0.001 then
			towardPlayer = flatDirection.Unit * 0.22
		end
	end

	local targetPosition = mouseBaseCFrame.Position + towardPlayer
	local targetRotation = mouseBaseCFrame.Rotation
	handTarget.CFrame = CFrame.new(targetPosition) * targetRotation * CFrame.new(
		offsetX,
		TARGET_HEIGHT,
		offsetZ
	)
end

updateTarget()

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	if humanoid.SeatPart ~= seat then
		return
	end

	-- Mouse movement is converted into a small hand movement across the mouse.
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

RunService.RenderStepped:Connect(function()
	local atComputer = humanoid.SeatPart == seat

	if not atComputer then
		-- Standing up or leaving the computer immediately hides the hand.
		interactionReady = false
	end

	if atComputer and not wasAtComputer then
		offsetX = 0
		offsetZ = 0
		updateTarget()
	end

	-- Being seated is not enough: wait for the server's end-of-animation signal.
	handIK.Enabled = atComputer and interactionReady
	wasAtComputer = atComputer
end)

