-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: CHAIR SIT + COMBINED TURN
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- IMPORTANT: Disable the older ChairSlideTest script.
--
-- Sequence:
-- 1. Press E; chair slides backward.
-- 2. Player sits.
-- 3. Chair slides toward the desk AND turns right at the same time.
-- 4. Chair smoothly straightens after reaching the desk.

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
local SCOOT_AND_TURN_TIME = 1.0
local STRAIGHTEN_TIME = 0.35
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

-- Tween a model's full pivot using one shared progress value.
-- CFrame:Lerp blends translation and rotation together throughout the tween.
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

prompt.Triggered:Connect(function(player)
    if busy then
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 or seat.Occupant then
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
        -- Position returns to the desk while the chair rotates right
        -- in the SAME tween, not in a separate movement afterward.
        local turnedAtDeskPivot =
            originalPivot * CFrame.Angles(0, math.rad(CAMERA_TURN_DEGREES), 0)

        tweenModelPivot(chair, pulledBackPivot, turnedAtDeskPivot, SCOOT_AND_TURN_TIME)

        -- Once the chair reaches the desk, smoothly turn it straight again.
        tweenModelPivot(chair, turnedAtDeskPivot, originalPivot, STRAIGHTEN_TIME)
    else
        warn("ChairSitTest: Roblox did not register the player as seated. Chair remains pulled back for inspection.")
    end

    prompt.Enabled = true
    busy = false
end)
