-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: CHAIR SLIDE TEST
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- Phase 1 only: press E to slide the chair straight backward, pause,
-- and return it. This is a movement test; it does not seat the player yet.

local TweenService = game:GetService("TweenService")

local setup = workspace:WaitForChild("Computer Model Prototype")
local chair = setup:WaitForChild("Chair")
local desk = setup:WaitForChild("Table")
local interactionPoint = setup:WaitForChild("Interaction point")

assert(chair:IsA("Model"), '"Chair" must be a Model.')
assert(desk:IsA("Model"), '"Table" must be a Model.')
assert(interactionPoint:IsA("BasePart"), '"Interaction point" must be a Part.')

local SLIDE_DISTANCE = 2.5
local SLIDE_TIME = 0.8
local PAUSE_TIME = 0.6

local prompt = interactionPoint:FindFirstChildOfClass("ProximityPrompt")
if not prompt then
    prompt = Instance.new("ProximityPrompt")
    prompt.Name = "ChairInteractionPrompt"
    prompt.Parent = interactionPoint
end

prompt.ActionText = "Test chair"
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

prompt.Triggered:Connect(function(_player)
    if busy then
        return
    end

    busy = true
    prompt.Enabled = false

    local originalPivot = chair:GetPivot()
    local deskCFrame = desk:GetBoundingBox()
    local towardDesk = deskCFrame.Position - originalPivot.Position
    towardDesk = Vector3.new(towardDesk.X, 0, towardDesk.Z)

    if towardDesk.Magnitude < 0.001 then
        warn("ChairSlideTest: Could not determine the direction toward the desk.")
        prompt.Enabled = true
        busy = false
        return
    end

    towardDesk = towardDesk.Unit

    -- Use the chair model's own forward axis, not the diagonal line between
    -- the centers of the desk and chair. Select whichever direction along
    -- that axis points away from the desk.
    local chairForward = originalPivot.LookVector
    chairForward = Vector3.new(chairForward.X, 0, chairForward.Z)

    if chairForward.Magnitude < 0.001 then
        warn("ChairSlideTest: Chair pivot has no usable horizontal forward direction.")
        prompt.Enabled = true
        busy = false
        return
    end

    chairForward = chairForward.Unit
    local awayFromDesk = chairForward
    if chairForward:Dot(towardDesk) > 0 then
        awayFromDesk = -chairForward
    end

    local pulledBackPivot = CFrame.new(awayFromDesk * SLIDE_DISTANCE) * originalPivot

    tweenModelPivot(chair, originalPivot, pulledBackPivot, SLIDE_TIME)
    task.wait(PAUSE_TIME)
    tweenModelPivot(chair, pulledBackPivot, originalPivot, SLIDE_TIME)

    prompt.Enabled = true
    busy = false
end)
