-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION PROTOTYPE: PULL OUT + TURN, SIT, RETURN
-- Place this Script in ServerScriptService in Roblox Studio.
--
-- IMPORTANT: Disable the older ChairSlideTest script.
--
-- Intended sequence:
-- 1. Press E.
-- 2. Chair pulls backward AND turns right at the same time.
-- 3. Player sits while the chair is pulled out and turned.
-- 4. Chair moves forward to its original desk position AND straightens.
--
-- The camera dip is handled by ChairCamera.client.lua in StarterPlayerScripts.
-- A sound ID can be added below to enable the quiet sitting thump.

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
local SEATED_PAUSE = 0.85

-- Optional: paste a Roblox audio asset ID here, e.g. "rbxassetid://123456789".
-- Leave blank until you have chosen an appropriate quiet chair thump.
local SIT_THUMP_SOUND_ID = ""

-- Negative yaw was the rightward direction in the previous test.
-- If it turns left from your viewing angle, change -12 to 12.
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

local sitThump = seat:FindFirstChild("SitThump")
if not sitThump then
    sitThump = Instance.new("Sound")
    sitThump.Name = "SitThump"
    sitThump.Volume = 0.35
    sitThump.PlaybackSpeed = 0.95
    sitThump.RollOffMaxDistance = 12
    sitThump.Parent = seat
end
sitThump.SoundId = SIT_THUMP_SOUND_ID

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

    -- Pull the chair backward and rotate it right in the SAME tween.
    local pulledBackTurnedPivot =
        CFrame.new(awayDirection * PULL_BACK_DISTANCE)
        * originalPivot
        * CFrame.Angles(0, math.rad(CAMERA_TURN_DEGREES), 0)

    tweenModelPivot(chair, originalPivot, pulledBackTurnedPivot, PULL_BACK_AND_TURN_TIME)

    -- Let the player sit while the chair is pulled out and turned.
    task.wait(0.15)
    seat:Sit(humanoid)

    local seatWaitStarted = os.clock()
    while seat.Occupant ~= humanoid and os.clock() - seatWaitStarted < 2 do
        task.wait(0.05)
    end

    if seat.Occupant == humanoid then
        cameraEvent:FireClient(player, "SitDown")
        if SIT_THUMP_SOUND_ID ~= "" then
            sitThump:Play()
        end

        task.wait(SEATED_PAUSE)

        -- Return to the original position and straighten in one smooth move.
        tweenModelPivot(chair, pulledBackTurnedPivot, originalPivot, RETURN_AND_STRAIGHTEN_TIME)
    else
        warn("ChairSitTest: Roblox did not register the player as seated. Chair remains pulled back for inspection.")
    end

    prompt.Enabled = true
    busy = false
end)
