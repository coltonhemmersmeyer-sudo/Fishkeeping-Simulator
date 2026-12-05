-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: PULL OUT, APPROACH, SIT, RETURN
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- Disable the older ChairSlideTest script while testing this version.
--
-- Sequence:
-- 1. Press E.
-- 2. Chair pulls backward and turns right.
-- 3. Player takes a short step toward the pulled-out chair.
-- 4. Player turns toward the desk and sits.
-- 5. Camera performs a small lift/dip.
-- 6. Chair returns and straightens.
--
-- The pull uses an R15 IKControl so the right hand reaches the chair backrest
-- and follows it while the chair moves. This is an IK pose, not a physics grip.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local setup = workspace:WaitForChild("Computer Model Prototype")
local chair = setup:WaitForChild("Chair")
local desk = setup:WaitForChild("Table")
local interactionPoint = setup:WaitForChild("Interaction point")
local seat = chair:WaitForChild("Seat")

assert(chair:IsA("Model"), '"Chair" must be a Model.')
assert(desk:IsA("Model"), '"Table" must be a Model.')
assert(interactionPoint:IsA("BasePart"), '"Interaction point" must be a Part.')
assert(seat:IsA("Seat"), '"Chair.Seat" must be a Roblox Seat.')

local PULL_BACK_DISTANCE = 2.5
local PULL_BACK_TIME = 0.9
local CHAIR_TURN_TIME = 0.35
local RETURN_AND_STRAIGHTEN_TIME = 1.0
local APPROACH_TIMEOUT = 2.0
local APPROACH_STOP_DISTANCE = 1.0
local SEATED_PAUSE = 0.85
local CAMERA_TURN_DEGREES = -12

-- R15 hand contact position relative to the chair seat.
-- Increase BACKREST_REACH if the hand stops short; decrease it if it reaches too far.
local BACKREST_REACH = 0.45
local BACKREST_HEIGHT = 0.95
local HAND_REACH_PAUSE = 0.30

local prompt = interactionPoint:FindFirstChildOfClass("ProximityPrompt")
if not prompt then
	prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ChairInteractionPrompt"
	prompt.Parent = interactionPoint
end

prompt.ActionText = "Sit at computer"
prompt.ObjectText = "Office chair"
prompt.KeyboardKeyCode = Enum.KeyCode.E
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false

local cameraEvent = ReplicatedStorage:FindFirstChild("ChairCameraEvent")
if not cameraEvent then
	cameraEvent = Instance.new("RemoteEvent")
	cameraEvent.Name = "ChairCameraEvent"
	cameraEvent.Parent = ReplicatedStorage
end

local powerEvent = ReplicatedStorage:FindFirstChild("ComputerPowerEvent")
if not powerEvent then
	powerEvent = Instance.new("RemoteEvent")
	powerEvent.Name = "ComputerPowerEvent"
	powerEvent.Parent = ReplicatedStorage
end

-- The client plays the hand movement, but the server owns the actual
-- power-button state so the red Neon indicator is visible to everyone.
powerEvent.OnServerEvent:Connect(function(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or seat.Occupant ~= humanoid then
		return
	end

	local powerButton = setup:FindFirstChild("PowerButton")
	if not powerButton or not powerButton:IsA("BasePart") then
		warn("ComputerPower: Add a BasePart named PowerButton inside Computer Model Prototype.")
		return
	end

	local turningOn = setup:GetAttribute("ComputerPowered") ~= true
	setup:SetAttribute("ComputerPowered", turningOn)

	if turningOn then
		powerButton.Material = Enum.Material.Neon
		powerButton.Color = Color3.fromRGB(255, 35, 35)
	else
		powerButton.Material = Enum.Material.SmoothPlastic
		powerButton.Color = Color3.fromRGB(55, 55, 60)
	end
end)

local busy = false

local function tweenModelPivot(model, _startPivot, goalPivot, duration)
	-- Do not anchor the chair while it is moving. If a player is seated,
	-- the Seat weld can connect the character to the chair assembly;
	-- anchoring the chair can freeze or jerk the seated character.
	-- Always begin from the chair's actual live pivot, then finish at the
	-- exact requested goal pivot.
	local actualStartPivot = model:GetPivot()

	local alpha = Instance.new("NumberValue")
	alpha.Value = 0

	local changedConnection = alpha:GetPropertyChangedSignal("Value"):Connect(function()
		if model.Parent then
			model:PivotTo(actualStartPivot:Lerp(goalPivot, alpha.Value))
		end
	end)

	local tween = TweenService:Create(
		alpha,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
		{ Value = 1 }
	)

	tween:Play()
	tween.Completed:Wait()

	if model.Parent then
		-- Apply the exact endpoint to prevent accumulated interpolation drift.
		model:PivotTo(goalPivot)
	end

	changedConnection:Disconnect()
	alpha:Destroy()
end
local function getAwayDirection(chairPivot, deskModel)
	local deskCFrame = deskModel:GetBoundingBox()
	local towardDesk = deskCFrame.Position - chairPivot.Position
	towardDesk = Vector3.new(towardDesk.X, 0, towardDesk.Z)

	if towardDesk.Magnitude < 0.001 then
		return nil
	end

	towardDesk = towardDesk.Unit

	local chairForward = chairPivot.LookVector
	chairForward = Vector3.new(chairForward.X, 0, chairForward.Z)

	if chairForward.Magnitude < 0.001 then
		return nil
	end

	chairForward = chairForward.Unit

	if chairForward:Dot(towardDesk) > 0 then
		chairForward = -chairForward
	end

	return chairForward
end

local function createRightHandGrab(character, humanoid, awayDirection)
	local rightUpperArm = character:FindFirstChild("RightUpperArm")
	local rightHand = character:FindFirstChild("RightHand")
	local chairPart = chair:FindFirstChild("Part")

	if not rightUpperArm or not rightHand or not chairPart or not chairPart:IsA("BasePart") then
		warn("ChairSitTest: R15 right arm or Chair.Part was not found.")
		return nil, nil
	end

	local targetWorldPosition =
		seat.Position
		+ awayDirection * BACKREST_REACH
		+ Vector3.new(0, BACKREST_HEIGHT, 0)

	local target = Instance.new("Attachment")
	target.Name = "TemporaryRightHandGrabTarget"
	target.Position = chairPart.CFrame:PointToObjectSpace(targetWorldPosition)
	target.Parent = chairPart

	local ik = Instance.new("IKControl")
	ik.Name = "ChairPullRightHandIK"
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = rightUpperArm
	ik.EndEffector = rightHand
	ik.Target = target
	ik.Weight = 1
	ik.SmoothTime = 0.12
	ik.Enabled = true
	ik.Parent = humanoid

	return ik, target
end

local function guidePlayerToSeat(humanoid, rootPart, awayDirection)
	-- The player approaches from the rear of the chair, on the side
	-- the chair was pulled toward. Keep the target at the player's height.
	local targetPosition = seat.Position + awayDirection * 1.15
	targetPosition = Vector3.new(targetPosition.X, rootPart.Position.Y, targetPosition.Z)

	humanoid:MoveTo(targetPosition)

	local started = os.clock()
	while humanoid.Health > 0 and os.clock() - started < APPROACH_TIMEOUT do
		local distance = (rootPart.Position - targetPosition).Magnitude
		if distance <= APPROACH_STOP_DISTANCE then
			break
		end
		task.wait(0.05)
	end

	-- Face the desk before sitting. Seat:Sit will then place the character
	-- into Roblox's standard seated pose.
	if rootPart.Parent then
		local faceDirection = -awayDirection
		local lookAt = rootPart.Position + faceDirection
		rootPart.CFrame = CFrame.lookAt(rootPart.Position, lookAt)
	end

	humanoid:Move(Vector3.zero, false)
end

prompt.Triggered:Connect(function(player)
	if busy then
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")

	if not humanoid or not rootPart or humanoid.Health <= 0 or seat.Occupant then
		return
	end

	busy = true
	prompt.Enabled = false

	local originalPivot = chair:GetPivot()
	local awayDirection = getAwayDirection(originalPivot, desk)

	if not awayDirection then
		warn("ChairSitTest: Could not calculate the chair's backward direction.")
		prompt.Enabled = true
		busy = false
		return
	end

	-- Split the chair movement into separate stages:
	-- 1. Slide straight backward.
	-- 2. Turn in place.
	-- 3. After the player sits, turn back in place.
	-- 4. Slide straight forward to the original position.
	local targetPosition = originalPivot.Position + awayDirection * PULL_BACK_DISTANCE
	local pulledBackStraightPivot = CFrame.new(targetPosition) * originalPivot.Rotation
	local worldYaw = CFrame.Angles(0, math.rad(CAMERA_TURN_DEGREES), 0)
	local pulledBackTurnedPivot =
		CFrame.new(targetPosition)
		* worldYaw
		* originalPivot.Rotation

	-- Reach back and place the R15 right hand on the chair backrest.
	local grabIK, grabTarget = createRightHandGrab(character, humanoid, awayDirection)
	if grabIK then
		task.wait(HAND_REACH_PAUSE)
	end

	-- The hand target is attached to Chair.Part, so IK follows the
	-- backrest during the straight backward slide and the separate turn.
	tweenModelPivot(chair, originalPivot, pulledBackStraightPivot, PULL_BACK_TIME)
	tweenModelPivot(chair, pulledBackStraightPivot, pulledBackTurnedPivot, CHAIR_TURN_TIME)

	-- Release the chair before walking around to sit.
	if grabIK then
		grabIK:Destroy()
	end
	if grabTarget then
		grabTarget:Destroy()
	end

	-- Give the player a short, controlled step toward the seat.
	guidePlayerToSeat(humanoid, rootPart, awayDirection)

	if humanoid.Health > 0 and seat.Occupant == nil then
		seat:Sit(humanoid)
	end

	local seatWaitStarted = os.clock()
	while seat.Occupant ~= humanoid and os.clock() - seatWaitStarted < 2 do
		task.wait(0.05)
	end

	if seat.Occupant == humanoid then
		cameraEvent:FireClient(player, "SitDown")
		task.wait(SEATED_PAUSE)

		-- Turn the chair back in place, using its live position so the
		-- rotation cannot pull it forward before the slide begins.
		local currentChairPivot = chair:GetPivot()
		local straightenedAtCurrentPosition =
			CFrame.new(currentChairPivot.Position) * pulledBackStraightPivot.Rotation
		tweenModelPivot(chair, currentChairPivot, straightenedAtCurrentPosition, CHAIR_TURN_TIME)

		-- Once the chair is straight again, slide it forward to its exact
		-- original position and orientation.
		local straightenedCurrentPivot = chair:GetPivot()
		tweenModelPivot(chair, straightenedCurrentPivot, originalPivot, RETURN_AND_STRAIGHTEN_TIME)

		-- Only now is the full chair-entry animation complete. Tell the
		-- client it may reveal the hand on the computer mouse.
		if seat.Occupant == humanoid then
			cameraEvent:FireClient(player, "ComputerReady")
		end
	else
		warn("ChairSitTest: Roblox did not register the player as seated. Check the Seat position and approach path.")
	end

	prompt.Enabled = true
	busy = false
end)
