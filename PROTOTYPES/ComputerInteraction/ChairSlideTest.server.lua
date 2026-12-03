-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: CHAIR SLIDE TEST
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- Phase 1 only: pressing E at "Interaction point" slides the complete
-- Chair model away from the desk, pauses, then returns it to its start.
-- This deliberately does NOT seat the player yet. Test the movement first.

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

-- Add the E prompt to the marker the user already created.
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

    -- Find the direction from the desk toward the chair.
    -- This makes the chair slide away from the desk regardless of map rotation.
    local deskCFrame, _deskSize = desk:GetBoundingBox()
    local awayFromDesk = originalPivot.Position - deskCFrame.Position
    awayFromDesk = Vector3.new(awayFromDesk.X, 0, awayFromDesk.Z)

    if awayFromDesk.Magnitude < 0.001 then
        warn("ChairSlideTest: Chair and desk centers are too close to determine slide direction.")
        prompt.Enabled = true
        busy = false
        return
    end

    awayFromDesk = awayFromDesk.Unit
    local pulledBackPivot = CFrame.new(awayFromDesk * SLIDE_DISTANCE) * originalPivot

    tweenModelPivot(chair, originalPivot, pulledBackPivot, SLIDE_TIME)
    task.wait(PAUSE_TIME)
    tweenModelPivot(chair, pulledBackPivot, originalPivot, SLIDE_TIME)

    prompt.Enabled = true
    busy = false
end)
