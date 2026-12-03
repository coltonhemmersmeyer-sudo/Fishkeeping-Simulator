-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: TWO-HAND CHAIR PULL + SIT
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- This edits the ORIGINAL ChairSlideTest. You do not need a ChairSitTest.
--
-- Sequence:
-- 1. Press E near the chair.
-- 2. Both R15 hands reach toward the chair backrest.
-- 3. Both hands follow the chair while it slides backward and turns slightly.
-- 4. Hands release.
-- 5. Character walks forward into the seat.
-- 6. Roblox seats the character; only then is the sitting camera/thud event fired.
-- 7. Chair returns to its starting position.
--
-- IK makes the hands reach a target; this is not a physics-based grip.
-- Adjust HAND_TARGET_HEIGHT / HAND_TARGET_DEPTH if the hands miss the backrest.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local setup = workspace:WaitForChild("Computer Model Prototype")
local chair = setup:WaitForChild("Chair")
local desk = setup:WaitForChild("Table")
local interactionPoint = setup:WaitForChild("Interaction point")
local seat = chair:WaitForChild("Seat")
local chairPart = chair:WaitForChild("Part")

assert(chair:IsA("Model"), '"Chair" must be a Model.')
assert(desk:IsA("Model"), '"Table" must be a Model.')
assert(interactionPoint:IsA("BasePart"), '"Interaction point" must be a Part.')
assert(seat:IsA("Seat"), '"Chair.Seat" must be a Roblox Seat.')
assert(chairPart:IsA("BasePart"), '"Chair.Part" must be a BasePart.')

local SLIDE_DISTANCE = 2.5
local SLIDE_AND_TURN_TIME = 0.9
local RETURN_TIME = 1.0
local HAND_REACH_PAUSE = 0.22
local WALK_IN_TIMEOUT = 2.5
local SIT_WAIT_TIMEOUT = 2.0
local CAMERA_TURN_DEGREES = -12

-- The target is on the backrest face, slightly behind the seat center.
-- If the hands reach through the backrest, reduce HAND_TARGET_DEPTH.
local HAND_TARGET_DEPTH = 0.18
local HAND_TARGET_HEIGHT = 0.82
local HAND_SPREAD = 0.30

local prompt = interactionPoint:FindFirstChildOfClass("ProximityPrompt")
if not prompt then
    prompt = Instance.new("ProximityPrompt")
    prompt.Name = "ChairInteractionPrompt"
    prompt.Parent = interactionPoint
end

prompt.ActionText = "Pull out chair"
prompt.ObjectText = "Office chair"
prompt.KeyboardKeyCode = Enum.KeyCode.E
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false

-- The existing first-person controller listens for this event.
-- It is fired only after Seat.Occupant confirms the player is seated.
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

    local changed = alpha:GetPropertyChangedSignal("Value"):Connect(function()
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

    changed:Disconnect()
    alpha:Destroy()
end

local function getAwayDirection(chairPivot)
    local deskCFrame = desk:GetBoundingBox()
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
    local rightUpperArm = character:FindFirstChild("RightUpperArm")
    local rightHand = character:FindFirstChild("RightHand")
    local leftUpperArm = character:FindFirstChild("LeftUpperArm")
    local leftHand = character:FindFirstChild("LeftHand")

    if not rightUpperArm or not rightHand or not leftUpperArm or not leftHand then
        warn("ChairSlideTest: This interaction requires an R15 character.")
        return {}, {}
    end

    local chairRight = chair:GetPivot().RightVector
    local backrestCenter =
        seat.Position
        + awayDirection * HAND_TARGET_DEPTH
        + Vector3.new(0, HAND_TARGET_HEIGHT, 0)

    local controls = {}
    local targets = {
        { upperArm = rightUpperArm, hand = rightHand, side = HAND_SPREAD, label = "Right" },
        { upperArm = leftUpperArm, hand = leftHand, side = -HAND_SPREAD, label = "Left" },
    }

    for _, info in ipairs(targets) do
        local targetWorldPosition = backrestCenter + chairRight * info.side

        local target = Instance.new("Attachment")
        target.Name = "Temporary" .. info.label .. "ChairHandTarget"
        target.Position = chairPart.CFrame:PointToObjectSpace(targetWorldPosition)
        target.Parent = chairPart

        local ik = Instance.new("IKControl")
        ik.Name = "Chair" .. info.label .. "HandIK"
        ik.Type = Enum.IKControlType.Position
        ik.ChainRoot = info.upperArm
        ik.EndEffector = info.hand
        ik.Target = target
        ik.Weight = 1
        ik.SmoothTime = 0.08
        ik.Enabled = true
        ik.Parent = humanoid

        table.insert(controls, ik)
        table.insert(controls, target)
    end

    return controls, targets
end

local function releaseGrab(instances)
    for _, instance in ipairs(instances) do
        if instance and instance.Parent then
            instance:Destroy()
        end
    end
end

local function walkIntoSeat(humanoid, rootPart, awayDirection)
    -- Walk forward from behind the chair toward the seat.
    -- awayDirection points backward, so its negative is forward into the chair.
    local targetPosition = seat.Position - awayDirection * 0.35
    targetPosition = Vector3.new(targetPosition.X, rootPart.Position.Y, targetPosition.Z)

    humanoid:MoveTo(targetPosition)

    local started = os.clock()
    while humanoid.Health > 0 and os.clock() - started < WALK_IN_TIMEOUT do
        if (rootPart.Position - targetPosition).Magnitude <= 0.65 then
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
    local awayDirection = getAwayDirection(originalPivot)

    if not awayDirection then
        warn("ChairSlideTest: Could not calculate the chair's backward direction.")
        prompt.Enabled = true
        busy = false
        return
    end

    local targetPosition = originalPivot.Position + awayDirection * SLIDE_DISTANCE
    local worldYaw = CFrame.Angles(0, math.rad(CAMERA_TURN_DEGREES), 0)
    local pulledBackPivot =
        CFrame.new(targetPosition)
        * worldYaw
        * CFrame.new(-originalPivot.Position)
        * originalPivot

    -- Both hands reach first. Their targets are attached to Chair.Part,
    -- so they travel with the chair during the pull.
    local grabInstances = createTwoHandGrab(character, humanoid, awayDirection)
    if #grabInstances > 0 then
        task.wait(HAND_REACH_PAUSE)
    end

    tweenModelPivot(chair, originalPivot, pulledBackPivot, SLIDE_AND_TURN_TIME)
    releaseGrab(grabInstances)

    -- Walk the character into the seat rather than leaving them behind it.
    if humanoid.Health > 0 and not seat.Occupant then
        walkIntoSeat(humanoid, rootPart, awayDirection)
    end

    if humanoid.Health > 0 and not seat.Occupant then
        -- Face the desk before seating. Seat:Sit is the final alignment step.
        local lookDirection = -awayDirection
        rootPart.CFrame = CFrame.lookAt(rootPart.Position, rootPart.Position + lookDirection)
        seat:Sit(humanoid)
    end

    local seated = false
    local waitStarted = os.clock()
    while humanoid.Health > 0 and os.clock() - waitStarted < SIT_WAIT_TIMEOUT do
        if seat.Occupant == humanoid then
            seated = true
            break
        end
        task.wait(0.05)
    end

    if seated then
        -- Fire only after Roblox confirms the character is actually in the Seat.
        cameraEvent:FireClient(player, "SitDown")
        task.wait(0.55)
        tweenModelPivot(chair, pulledBackPivot, originalPivot, RETURN_TIME)
    else
        warn("ChairSlideTest: Character did not become the Seat occupant. Check the Seat position and walk-in path.")
        -- Do not play the sitting thud/camera effect if seating failed.
        tweenModelPivot(chair, pulledBackPivot, originalPivot, RETURN_TIME)
    end

    prompt.Enabled = true
    busy = false
end)
