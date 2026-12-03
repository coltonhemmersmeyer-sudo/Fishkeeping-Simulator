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
-- Note: This is a movement-and-sit prototype, not a custom crawl animation.
-- A true climb/crawl motion will require a custom Roblox animation asset.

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

    -- Apply yaw around WORLD Y so the chair turns horizontally instead
    -- of rotating around a potentially tilted model-pivot axis.
    local targetPosition = originalPivot.Position + awayDirection * PULL_BACK_DISTANCE
    local worldYaw = CFrame.Angles(0, math.rad(CAMERA_TURN_DEGREES), 0)
    local pulledBackTurnedPivot =
        CFrame.new(targetPosition)
        * worldYaw
        * CFrame.new(-originalPivot.Position)
        * originalPivot

    tweenModelPivot(chair, originalPivot, pulledBackTurnedPivot, PULL_BACK_AND_TURN_TIME)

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

        tweenModelPivot(chair, pulledBackTurnedPivot, originalPivot, RETURN_AND_STRAIGHTEN_TIME)
    else
        warn("ChairSitTest: Roblox did not register the player as seated. Check the Seat position and approach path.")
    end

    prompt.Enabled = true
    busy = false
end)
