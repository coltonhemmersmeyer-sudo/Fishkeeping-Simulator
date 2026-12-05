-- FISHKEEPING SIMULATOR
-- COMPUTER POWER BUTTON + LEFT HAND / KEYBOARD POSITION
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- Required objects inside Workspace > Computer Model Prototype:
--   PowerButton        (a BasePart placed on the computer)
--   KeyboardHandTarget (an invisible-position marker Part on the keyboard)
--
-- After the chair sequence finishes, press E to have the left hand
-- press the power button. The button turns Neon red, then the left hand
-- moves to the keyboard. The mouse-hand script is enabled afterward.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local setup = workspace:WaitForChild("Computer Model Prototype")
local chair = setup:WaitForChild("Chair")
local seat = chair:WaitForChild("Seat")
local powerButton = setup:WaitForChild("PowerButton")
local keyboardTarget = setup:WaitForChild("KeyboardHandTarget")

assert(powerButton:IsA("BasePart"), "PowerButton must be a Part or other BasePart.")
assert(keyboardTarget:IsA("BasePart"), "KeyboardHandTarget must be a Part or other BasePart.")

local cameraEvent = ReplicatedStorage:WaitForChild("ChairCameraEvent")
local powerEvent = ReplicatedStorage:WaitForChild("ComputerPowerEvent")

local leftUpperArm = character:WaitForChild("LeftUpperArm")
local leftHand = character:WaitForChild("LeftHand")

-- Both marker parts are position targets only; they should not collide.
keyboardTarget.Anchored = true
keyboardTarget.CanCollide = false
keyboardTarget.CanTouch = false
keyboardTarget.CanQuery = false
keyboardTarget.Transparency = 1

local handTarget = Instance.new("Part")
handTarget.Name = "ComputerLeftHandTarget"
handTarget.Size = Vector3.new(0.12, 0.12, 0.12)
handTarget.Transparency = 1
handTarget.Anchored = true
handTarget.CanCollide = false
handTarget.CanTouch = false
handTarget.CanQuery = false
handTarget.Parent = setup

local leftIK = Instance.new("IKControl")
leftIK.Name = "ComputerLeftHandIK"
leftIK.Type = Enum.IKControlType.Position
leftIK.ChainRoot = leftUpperArm
leftIK.EndEffector = leftHand
leftIK.Target = handTarget
leftIK.Weight = 1
leftIK.SmoothTime = 0.12
leftIK.Enabled = false
leftIK.Parent = humanoid

local ready = false
local sequenceRunning = false
local powered = setup:GetAttribute("ComputerPowered") == true

local function tweenTarget(goalCFrame, duration)
	local tween = TweenService:Create(
		handTarget,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
		{ CFrame = goalCFrame }
	)
	tween:Play()
	tween.Completed:Wait()
end

local function moveLeftHandToKeyboard()
	handTarget.CFrame = keyboardTarget.CFrame
	leftIK.Enabled = true
end

cameraEvent.OnClientEvent:Connect(function(action)
	if action == "ComputerReady" and humanoid.SeatPart == seat then
		ready = true

		-- If the computer was already powered during an earlier visit,
		-- simply put the left hand back on the keyboard.
		if powered then
			moveLeftHandToKeyboard()
			setup:SetAttribute("ComputerMouseReady", true)
			setup:SetAttribute("ComputerZoomed", true)
		end
	end
end)

local eHeld = false
local E_HOLD_TO_POWER_OFF = 1.0

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode ~= Enum.KeyCode.E then
		return
	end

	-- Do not treat E typed into a browser/search TextBox as a computer command.
	if UserInputService:GetFocusedTextBox() ~= nil then
		return
	end
	if gameProcessed or not ready or humanoid.SeatPart ~= seat or sequenceRunning then
		return
	end

	if powered then
		-- Turning the computer off requires a deliberate one-second hold.
		eHeld = true
		task.delay(E_HOLD_TO_POWER_OFF, function()
			if not eHeld or not powered or not ready
				or humanoid.SeatPart ~= seat or sequenceRunning then
				return
			end

			sequenceRunning = true
			powerEvent:FireServer()
			powered = false
			setup:SetAttribute("ComputerMouseReady", false)
			setup:SetAttribute("ComputerZoomed", false)
			leftIK.Enabled = false
			sequenceRunning = false
		end)
		return
	end

	-- Powering on remains a normal E press.
	sequenceRunning = true

	local buttonTop = powerButton.CFrame
		* CFrame.new(0, powerButton.Size.Y * 0.5 + 0.07, 0)

	handTarget.CFrame = buttonTop
	leftIK.Enabled = true

	task.wait(0.45)
	tweenTarget(buttonTop * CFrame.new(0, -0.055, 0), 0.16)

	powerButton.Material = Enum.Material.Neon
	powerButton.Color = Color3.fromRGB(255, 35, 35)
	powerEvent:FireServer()

	task.wait(0.12)
	tweenTarget(keyboardTarget.CFrame, 0.65)

	powered = true
	setup:SetAttribute("ComputerMouseReady", true)
	setup:SetAttribute("ComputerZoomed", true)
	sequenceRunning = false
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.E then
		eHeld = false
	end
end)

-- If the player leaves the computer during the sequence, stop holding
-- the hand IK. The computer's powered state and red button remain.
humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
	if humanoid.SeatPart ~= seat then
		ready = false
		sequenceRunning = false
		setup:SetAttribute("ComputerMouseReady", false)
		setup:SetAttribute("ComputerZoomed", false)
		leftIK.Enabled = false
	end
end)
