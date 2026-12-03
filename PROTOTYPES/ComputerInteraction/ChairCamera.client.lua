-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION: FIRST-PERSON SITTING CAMERA MOTION
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local cameraEvent = ReplicatedStorage:WaitForChild("ChairCameraEvent")

local LIFT_OFFSET = Vector3.new(0, 0.18, 0.02)
local LAND_OFFSET = Vector3.new(0, -0.14, 0.07)
local LIFT_TIME = 0.20
local LAND_TIME = 0.16
local SETTLE_TIME = 0.35

local activeTweens = {}

local function getHumanoid()
    local character = player.Character
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

local function playOffsetTween(humanoid, offset, duration)
    local tween = TweenService:Create(
        humanoid,
        TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { CameraOffset = offset }
    )
    table.insert(activeTweens, tween)
    tween:Play()
    return tween
end

local function playSitEffect()
    local humanoid = getHumanoid()
    if not humanoid then
        return
    end

    for _, tween in ipairs(activeTweens) do
        tween:Cancel()
    end
    table.clear(activeTweens)

    -- Preserve the camera's normal offset from the walking camera script.
    local normalOffset = humanoid.CameraOffset
    local lift = playOffsetTween(humanoid, normalOffset + LIFT_OFFSET, LIFT_TIME)
    lift.Completed:Wait()

    if not humanoid.Parent or humanoid.Health <= 0 then
        return
    end

    local land = playOffsetTween(humanoid, normalOffset + LAND_OFFSET, LAND_TIME)
    land.Completed:Wait()

    if not humanoid.Parent or humanoid.Health <= 0 then
        return
    end

    playOffsetTween(humanoid, normalOffset, SETTLE_TIME)
end

cameraEvent.OnClientEvent:Connect(function(action)
    if action == "SitDown" then
        task.spawn(playSitEffect)
    end
end)

player.CharacterAdded:Connect(function(character)
    local humanoid = character:WaitForChild("Humanoid")
    table.clear(activeTweens)
    humanoid.CameraOffset = Vector3.new(0, 0.3, 0)
end)
