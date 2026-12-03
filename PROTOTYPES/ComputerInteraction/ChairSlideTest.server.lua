-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: PULL OUT, APPROACH, SIT, RETURN
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- Sequence:
-- 1. Press E.
-- 2. Chair pulls backward and turns right.
-- 3. Player takes a short step toward the pulled-out chair.
-- 4. Player turns toward the chair and walks in to sit.
-- 5. Camera performs a small lift/dip.
-- 6. Chair returns and straightens.
--
-- The pull uses R15 IKControls so both hands reach the chair backrest
-- and follow it while the chair moves. This is an IK pose, not a physics grip.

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
local PULL_BACK_AND_TURN_TIME = 0.9
local RETURN_AND_STRAIGHTEN_TIME = 1.0
local APPROACH_TIMEOUT = 2.0
local APPROACH_STOP_DISTANCE = 1.0
local SEATED_PAUSE = 0.85
local CAMERA_TURN_DEGREES = -12

-- R15 hand contact position relative to the chair seat.
local BACKREST_REACH = 0.45
local BACKREST_HEIGHT = 0.95
local HAND_SPREAD = 0.30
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

local busy = false

local function tweenModelPivot(model, startPivot, goalPivot, duration)
	local alpha = Instance.new("NumberValue")
	alpha.Value = 0

	local changedConnection = alpha:GetPropertyChangedSignal("Value"):Connect(function()
		if model.Parent then
			model:PivotTo(startPivot:Lerp(goalPivot, alpha.Value))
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

local function createTwoHandGrab(character, humanoid, awayDirection)
	local chairPart = chair:FindFirstChild("Part")

	local rightUpperArm = character:FindFirstChild("RightUpperArm")
	local rightHand = character:FindFirstChild("RightHand")
	local leftUpperArm = character:FindFirstChild("LeftUpperArm")
	local leftHand = character:FindFirstChild("LeftHand")

	if not rightUpperArm or not rightHand or not leftUpperArm or not leftHand
		or not chairPart or not chairPart:IsA("BasePart") then
		warn("ChairSlideTest: R15 arms or Chair.Part were not found.")
		return {}
	end

	local chairRight = chair:GetPivot().RightVector
	local backrestCenter =
		seat.Position
		+ awayDirection * BACKREST_REACH
		+ Vector3.new(0, BACKREST_HEIGHT, 0)

	local arms = {
		{ upperArm = rightUpperArm, hand = rightHand, side = HAND_SPREAD, name = "Right" },
		{ upperArm = leftUpperArm, hand = leftHand, side = -HAND_SPREAD, name = "Left" },
	}

	local created = {}

	for _, arm in ipairs(arms) do
		local targetWorldPosition = backrestCenter + chairRight * arm.side

		local target = Instance.new("Attachment")
		target.Name = "Temporary" .. arm.name .. "HandGrabTarget"
		target.Position = chairPart.CFrame:PointToObjectSpace(targetWorldPosition)
		target.Parent = chairPart

		local ik = Instance.new("IKControl")
		ik.Name = "ChairPull" .. arm.name .. "HandIK"
		ik.Type = Enum.IKControlType.Position
		ik.ChainRoot = arm.upperArm
		ik.EndEffector = arm.hand
		ik.Target = target
		ik.Weight = 1
		ik.SmoothTime = 0.12
		ik.Enabled = true
		ik.Parent = humanoid

		table.insert(created, ik)
		table.insert(created, target)
	end

	return created
end

local function guidePlayerToSeat(humanoid, rootPart, awayDirection)
	-- Face toward the chair/desk before walking in.
	local faceDirection = -awayDirection
	rootPart.CFrame = CFrame.lookAt(
		rootPart.Position,
		rootPart.Position + faceDirection
	)

	-- Walk forward from behind the pulled-out chair toward the seat.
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
		warn("ChairSlideTest: Could not calculate the chair's backward direction.")
		prompt.Enabled = true
		busy = false
		return
	end

	-- Apply yaw around WORLD Y so the chair turns horizontally instead
	-- of rotating around a potentially tilted model-pivot axis.
	local targetPosition = originalPivot.Position + awayDirection * PULL_BACK_DISTANCE
	local worldYaw = CFrame.Angles(0, math.rad(CAMERA_TURN_DEGREES), 0)
	local pulledBackTurnedPivot =
		CFrame.new(targetPosition)
		* worldYaw
		* CFrame.new(-originalPivot.Position)
		* originalPivot

	-- Freeze the character at the exact spot where E was pressed.
	-- This keeps the body still while both arms reach and the chair is pulled out.
	local oldAnchored = rootPart.Anchored
	local oldWalkSpeed = humanoid.WalkSpeed
	local oldAutoRotate = humanoid.AutoRotate
	local oldUseJumpPower = humanoid.UseJumpPower
	local oldJumpPower = humanoid.JumpPower
	local oldJumpHeight = humanoid.JumpHeight
	-- Put the player at a consistent standing spot behind the chair,
	-- facing toward the desk. This avoids reaching from random distances.
	local stagingDistance = PULL_BACK_DISTANCE + 1.15 + 1.25
	local stagingPosition = seat.Position + awayDirection * stagingDistance
	stagingPosition = Vector3.new(stagingPosition.X, rootPart.Position.Y, stagingPosition.Z)
	local startingCharacterCFrame = CFrame.lookAt(
		stagingPosition,
		stagingPosition - awayDirection
	)

	humanoid.WalkSpeed = 0
	humanoid.AutoRotate = false
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	rootPart.CFrame = startingCharacterCFrame
	rootPart.Anchored = true

	-- Both hands reach opposite sides of the backrest and follow it during the pull.
	local grabInstances = createTwoHandGrab(character, humanoid, awayDirection)
	if #grabInstances > 0 then
		task.wait(HAND_REACH_PAUSE)
	end

	tweenModelPivot(chair, originalPivot, pulledBackTurnedPivot, PULL_BACK_AND_TURN_TIME)

	-- Release both hands and unfreeze the character before moving forward.
	for _, instance in ipairs(grabInstances) do
		if instance and instance.Parent then
			instance:Destroy()
		end
	end

	rootPart.Anchored = oldAnchored
	humanoid.WalkSpeed = oldWalkSpeed
	humanoid.AutoRotate = oldAutoRotate
	humanoid.UseJumpPower = oldUseJumpPower
	humanoid.JumpPower = oldJumpPower
	humanoid.JumpHeight = oldJumpHeight

	-- Turn toward the chair, then walk forward into the seat.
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

		tweenModelPivot(chair, pulledBackTurnedPivot, originalPivot, RETURN_AND_STRAIGHTEN_TIME)
	else
		warn("ChairSlideTest: Roblox did not register the player as seated. Check the Seat position and approach path.")
	end

	prompt.Enabled = true
	busy = false
end)
