-- FISHKEEPING SIMULATOR
-- FIRST-PERSON BODY VISIBILITY
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- Keeps the body visible in first person while hiding only the head.
-- Runs after the camera update so the default camera transparency does not
-- immediately overwrite the local visibility settings.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local BIND_NAME = "FishkeepingFirstPersonBodyVisibility"

local function applyBodyVisibility(character)
	RunService:UnbindFromRenderStep(BIND_NAME)

	local visibleFirstPersonParts = {
		LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
		RightUpperArm = true, RightLowerArm = true, RightHand = true,
	}

	local function updatePart(instance)
		if not instance:IsA("BasePart") then return end
		-- Keep the two arms visible for the camera grip, but hide the head,
		-- torso, and legs so the character's body does not fill the first-person view.
		instance.LocalTransparencyModifier = visibleFirstPersonParts[instance.Name] and 0 or 1
	end

	for _, instance in ipairs(character:GetDescendants()) do
		updatePart(instance)
	end

	local descendantConnection = character.DescendantAdded:Connect(updatePart)

	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function()
		if not character.Parent then
			RunService:UnbindFromRenderStep(BIND_NAME)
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
