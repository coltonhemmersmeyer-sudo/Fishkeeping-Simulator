-- FISHKEEPING SIMULATOR
-- FIRST-PERSON BODY VISIBILITY
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- Shows the player's body in first person while hiding the head so it
-- does not block the camera. This script does not control camera movement.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local function applyBodyVisibility(character)
    local function updatePart(instance)
        if not instance:IsA("BasePart") then
            return
        end

        if instance.Name == "Head" then
            instance.LocalTransparencyModifier = 1
        else
            instance.LocalTransparencyModifier = 0
        end
    end

    for _, instance in ipairs(character:GetDescendants()) do
        updatePart(instance)
    end

    local descendantConnection = character.DescendantAdded:Connect(updatePart)
    local renderConnection

    renderConnection = RunService.RenderStepped:Connect(function()
        if not character.Parent then
            renderConnection:Disconnect()
            descendantConnection:Disconnect()
            return
        end

        for _, instance in ipairs(character:GetDescendants()) do
            updatePart(instance)
        end
    end)
end

if player.Character then
    applyBodyVisibility(player.Character)
end

player.CharacterAdded:Connect(applyBodyVisibility)
