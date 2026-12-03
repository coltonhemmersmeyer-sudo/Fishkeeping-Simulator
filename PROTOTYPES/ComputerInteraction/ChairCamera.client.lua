-- FISHKEEPING SIMULATOR
-- COMPUTER INTERACTION: SMALL CAMERA DIP WHEN SITTING
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local cameraEvent = ReplicatedStorage:WaitForChild("ChairCameraEvent")

local activeTween

cameraEvent.OnClientEvent:Connect(function(action)
    if action ~= "SitDown" then
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    if activeTween then
        activeTween:Cancel()
    end

    -- Roblox's normal camera continues following the seated character.
    -- This tiny dip adds a little weight to the sitting motion.
    local originalOffset = humanoid.CameraOffset
    local dipOffset = originalOffset + Vector3.new(0, -0.22, 0.08)

    local dipTween = TweenService:Create(
        humanoid,
        TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { CameraOffset = dipOffset }
    )

    activeTween = dipTween
    dipTween:Play()
    dipTween.Completed:Wait()

    if humanoid.Parent then
        local settleTween = TweenService:Create(
            humanoid,
            TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            { CameraOffset = originalOffset }
        )

        activeTween = settleTween
        settleTween:Play()
        settleTween.Completed:Wait()
    end

    activeTween = nil
end)
