-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: CHAIR SIT + CAMERA ANGLE TEST
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- IMPORTANT:
-- Disable the older ChairSlideTest script before enabling this one.
--
-- Test sequence:
-- 1. Press E.
-- 2. Chair slides backward.
-- 3. Player is seated on the chair's Seat.
-- 4. Chair slides forward while turning slightly RIGHT.
-- 5. Once in position, chair turns back to its normal straight orientation.
--
-- This does not yet add custom animations, a seated camera,
-- hand placement, or computer interaction.

local TweenService = game:GetService("TweenService")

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
local PULL_BACK_TIME = 0.8
local SCOOT_FORWARD_TIME = 1.0
local TURN_BACK_TIME = 0.35

-- Negative yaw is the opposite turn from the previous version.
-- If this still turns left in your view, change -12 to 12.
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

local busy = false

local function tweenModelPivot(model, startPivot, goalPivot, duration)
    local pivotValue = Instance.new("CFrameValue")
    pivotValue.Value = startPivot

    local changedConnection = pivotValue:GetPropertyChangedSignal("Value"):Connect(function()
        if model.Parent then
            model:PivotTo(pivotValue.Value)
        end
    end)

    local tween = TweenService:Create(
        pivotValue,
        TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
        { Value = goalPivot }
    )

    tween:Play()
    tween.Completed:Wait()

    if model.Parent then
        model:PivotTo(goalPivot)
    end

    changedConnection:Disconnect()
    pivotValue:Destroy()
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

prompt.Triggered:Connect(function(player)
    if busy then
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    if seat.Occupant then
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

    local pulledBackPivot = CFrame.new(awayDirection * PULL_BACK_DISTANCE) * originalPivot

    tweenModelPivot(chair, originalPivot, pulledBackPivot, PULL_BACK_TIME)
    task.wait(0.15)

    seat:Sit(humanoid)

    local seatWaitStarted = os.clock()
    while seat.Occupant ~= humanoid and os.clock() - seatWaitStarted < 2 do
        task.wait(0.05)
    end

    if seat.Occupant == humanoid then
        -- Scoot forward with a small temporary rightward turn.
        local turnedAtDeskPivot =
            originalPivot * CFrame.Angles(0, math.rad(CAMERA_TURN_DEGREES), 0)

        tweenModelPivot(chair, pulledBackPivot, turnedAtDeskPivot, SCOOT_FORWARD_TIME)

        -- Straighten the chair again without changing its final position.
        tweenModelPivot(chair, turnedAtDeskPivot, originalPivot, TURN_BACK_TIME)
    else
        warn("ChairSitTest: Roblox did not register the player as seated. Chair remains pulled back for inspection.")
    end

    prompt.Enabled = true
    busy = false
end)
