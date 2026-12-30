-- FISHKEEPING SIMULATOR
-- BETTA BAG RELEASE + SIMPLE TANK-BOUNDED SWIMMING
-- Place this Script in ServerScriptService as BettaFishSystem.
--
-- The delivery script creates a BettaDeliveryBag model at the fish stand.
-- This script adds a Release Fish prompt to that bag. The player must have
-- a WaterFillZone aquarium with some water before releasing the fish.

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local carryRemote = ReplicatedStorage:FindFirstChild("BettaFishCarryEvent") or Instance.new("RemoteEvent")
carryRemote.Name = "BettaFishCarryEvent"
carryRemote.Parent = ReplicatedStorage

local SWIM_SPEED = 1.15
local TURN_SPEED = 2.2
local TARGET_REACH_DISTANCE = 0.35
local MIN_WATER_RATIO = 0.12

local swimmers = {}
local handledBags = {}
local heldBags = {}
local busyPlayers = {}

local function getNearestWaterZone(position)
	local bestMarker, bestDistance
	for _, object in ipairs(workspace:GetDescendants()) do
		if object:IsA("BasePart") and object.Name == "WaterFillZone" then
			local tank = object:FindFirstAncestorOfClass("Model")
			if tank then
				local capacity = tank:GetAttribute("TankCapacityGallons") or 5
				local gallons = tank:GetAttribute("WaterGallons") or 0
				local ratio = math.clamp(gallons / math.max(capacity, 0.01), 0, 1)
				if ratio >= MIN_WATER_RATIO then
					local distance = (object.Position - position).Magnitude
					if not bestDistance or distance < bestDistance then
						bestMarker, bestDistance = object, distance
					end
				end
			end
		end
	end
	return bestMarker
end

local function makeFishPart(model, name, size, color, shape, localCFrame)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CFrame = localCFrame
	part.Parent = model
	return part
end

local function createBettaFish()
	local fish = Instance.new("Model")
	fish.Name = "BettaFish"
	local bodyColor = Color3.fromRGB(30, 125, 205)
	local finColor = Color3.fromRGB(205, 55, 145)
	local body = makeFishPart(fish, "Body", Vector3.new(0.78, 0.34, 0.30), bodyColor, Enum.PartType.Ball, CFrame.new())
	makeFishPart(fish, "TailFin", Vector3.new(0.42, 0.48, 0.10), finColor, Enum.PartType.Wedge, CFrame.new(0, 0, 0.48) * CFrame.Angles(0, math.rad(180), 0))
	makeFishPart(fish, "DorsalFin", Vector3.new(0.36, 0.18, 0.22), finColor, Enum.PartType.Wedge, CFrame.new(0, 0.20, 0.05))
	makeFishPart(fish, "LowerFin", Vector3.new(0.34, 0.16, 0.20), finColor, Enum.PartType.Wedge, CFrame.new(0, -0.19, 0.04) * CFrame.Angles(math.rad(180), 0, 0))
	makeFishPart(fish, "EyeLeft", Vector3.new(0.075, 0.075, 0.075), Color3.new(0.02,0.02,0.03), Enum.PartType.Ball, CFrame.new(-0.22, 0.07, -0.125))
	makeFishPart(fish, "EyeRight", Vector3.new(0.075, 0.075, 0.075), Color3.new(0.02,0.02,0.03), Enum.PartType.Ball, CFrame.new(-0.22, 0.07, 0.125))
	fish.PrimaryPart = body
	fish:SetAttribute("IsFish", true)
	CollectionService:AddTag(fish, "Fish")
	return fish
end

local function randomPointInWater(marker, tank)
	local capacity = tank:GetAttribute("TankCapacityGallons") or 5
	local gallons = tank:GetAttribute("WaterGallons") or 0
	local ratio = math.clamp(gallons / math.max(capacity, 0.01), 0, 1)
	local usableHeight = marker.Size.Y * ratio
	local localPoint = Vector3.new(
		(math.random() - 0.5) * marker.Size.X * 0.66,
		-marker.Size.Y * 0.5 + math.max(0.08, usableHeight * (0.25 + math.random() * 0.55)),
		(math.random() - 0.5) * marker.Size.Z * 0.66
	)
	return marker.CFrame:PointToWorldSpace(localPoint)
end

local function addSwimmer(fish, marker, tank)
	swimmers[fish] = {
		marker = marker,
		tank = tank,
		position = randomPointInWater(marker, tank),
		target = nil,
		direction = Vector3.new(1, 0, 0),
		turn = 0,
	}
	fish:PivotTo(CFrame.lookAt(swimmers[fish].position, swimmers[fish].position + swimmers[fish].direction))
end

local function setBagPhysics(bag, carried)
	for _, part in ipairs(bag:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = not carried
			part.Massless = carried
		end
	end
end

local function dropBag(player)
	local bag = heldBags[player]
	if not bag or not bag.Parent then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local weld = bag.PrimaryPart and bag.PrimaryPart:FindFirstChild("BettaCarryWeld")
	if weld then weld:Destroy() end
	heldBags[player] = nil
	player:SetAttribute("HoldingBettaBag", false)
	bag:PivotTo(root.CFrame * CFrame.new(0, -1.8, -2))
	setBagPhysics(bag, false)
	local prompt = bag.PrimaryPart:FindFirstChild("PickUpBettaPrompt")
	if prompt then prompt.Enabled = true end
	carryRemote:FireClient(player, "BettaCarryEnd")
end

local function pickupBag(bag, player)
	if heldBags[player] or player:GetAttribute("HoldingBettaBag") then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root then return end
	local primary = bag.PrimaryPart
	if not primary then return end
	local prompt = primary:FindFirstChild("PickUpBettaPrompt")
	if prompt then prompt.Enabled = false end
	setBagPhysics(bag, true)
	bag:PivotTo(root.CFrame * CFrame.new(0, 0.1, -1.45))
	local weld = Instance.new("WeldConstraint")
	weld.Name = "BettaCarryWeld"
	weld.Part0 = root
	weld.Part1 = primary
	weld.Parent = primary
	heldBags[player] = bag
	player:SetAttribute("HoldingBettaBag", true)
	carryRemote:FireClient(player, "BettaCarryStart")
end

local function addFishToTank(marker, player)
	local bag = heldBags[player]
	if not bag or not bag.Parent or busyPlayers[player] then return end
	local tank = marker:FindFirstAncestorOfClass("Model")
	if not tank then return end
	local capacity = tank:GetAttribute("TankCapacityGallons") or 5
	local gallons = tank:GetAttribute("WaterGallons") or 0
	if gallons / math.max(capacity, 0.01) < MIN_WATER_RATIO then
		warn("BettaFishSystem: Add enough water before adding the Betta.")
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - marker.Position).Magnitude > 10 then return end

	busyPlayers[player] = true
	local weld = bag.PrimaryPart and bag.PrimaryPart:FindFirstChild("BettaCarryWeld")
	if weld then weld:Destroy() end
	heldBags[player] = nil
	player:SetAttribute("HoldingBettaBag", false)

	local fish = createBettaFish()
	fish.Parent = tank
	addSwimmer(fish, marker, tank)
	bag:Destroy()
	busyPlayers[player] = nil
	carryRemote:FireClient(player, "BettaCarryEnd")
end

local function setupBag(bag)
	if not bag:IsA("Model") or bag.Name ~= "BettaDeliveryBag" or handledBags[bag] then return end
	handledBags[bag] = true
	task.delay(0.15, function()
		if not bag.Parent then return end
		local primary = bag.PrimaryPart or bag:FindFirstChildWhichIsA("BasePart", true)
		if not primary then
			warn("BettaFishSystem: BettaDeliveryBag needs a BasePart.")
			return
		end
		bag.PrimaryPart = primary
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "PickUpBettaPrompt"
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.ActionText = "Pick up"
		prompt.ObjectText = "Betta delivery"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0.35
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = primary
		prompt.Triggered:Connect(function(player)
			if bag.Parent then pickupBag(bag, player) end
		end)
	end)
end

for _, child in ipairs(workspace:GetChildren()) do setupBag(child) end
workspace.ChildAdded:Connect(setupBag)

local function connectTankPrompt(marker)
	if not marker:IsA("BasePart") or marker.Name ~= "WaterFillZone" then return end
	task.spawn(function()
		local prompt = marker:FindFirstChild("PourWaterPrompt")
		local attempts = 0
		while marker.Parent and (not prompt or not prompt:IsA("ProximityPrompt")) and attempts < 100 do
			attempts += 1
			task.wait(0.1)
			prompt = marker:FindFirstChild("PourWaterPrompt")
		end
		if not prompt or not prompt:IsA("ProximityPrompt") then return end
		if prompt:GetAttribute("BettaHandlerConnected") then return end
		prompt:SetAttribute("BettaHandlerConnected", true)
		prompt.Triggered:Connect(function(player)
			addFishToTank(marker, player)
		end)
	end)
end

for _, item in ipairs(workspace:GetDescendants()) do
	if item:IsA("BasePart") and item.Name == "WaterFillZone" then connectTankPrompt(item) end
end
workspace.DescendantAdded:Connect(function(item)
	if item:IsA("BasePart") and item.Name == "WaterFillZone" then task.defer(connectTankPrompt, item) end
end)

carryRemote.OnServerEvent:Connect(function(player, action)
	if action == "DropBetta" then dropBag(player) end
end)

Players.PlayerRemoving:Connect(function(player)
	if heldBags[player] then
		local bag = heldBags[player]
		local weld = bag.PrimaryPart and bag.PrimaryPart:FindFirstChild("BettaCarryWeld")
		if weld then weld:Destroy() end
		if bag.Parent then bag:Destroy() end
		heldBags[player] = nil
	end
end)

local accumulator = 0
RunService.Heartbeat:Connect(function(deltaTime)
	accumulator += deltaTime
	if accumulator < 0.08 then return end
	local dt = accumulator
	accumulator = 0

	for fish, state in pairs(swimmers) do
		if not fish.Parent or not state.marker.Parent or not state.tank.Parent then
			swimmers[fish] = nil
			continue
		end

		if not state.target or (state.target - state.position).Magnitude < TARGET_REACH_DISTANCE then
			state.target = randomPointInWater(state.marker, state.tank)
		end

		local offset = state.target - state.position
		local desired = offset.Magnitude > 0.001 and offset.Unit or state.direction
		local blend = math.clamp(TURN_SPEED * dt, 0, 1)
		state.direction = (state.direction:Lerp(desired, blend)).Unit
		local step = math.min(offset.Magnitude, SWIM_SPEED * dt)
		state.position += state.direction * step

		local localPosition = state.marker.CFrame:PointToObjectSpace(state.position)
		local half = state.marker.Size * 0.5
		local capacity = state.tank:GetAttribute("TankCapacityGallons") or 5
		local gallons = state.tank:GetAttribute("WaterGallons") or 0
		local ratio = math.clamp(gallons / math.max(capacity, 0.01), 0, 1)
		local topY = -half.Y + state.marker.Size.Y * ratio - 0.12
		localPosition = Vector3.new(
			math.clamp(localPosition.X, -half.X * 0.36, half.X * 0.36),
			math.clamp(localPosition.Y, -half.Y + 0.10, math.max(-half.Y + 0.10, topY)),
			math.clamp(localPosition.Z, -half.Z * 0.36, half.Z * 0.36)
		)
		state.position = state.marker.CFrame:PointToWorldSpace(localPosition)
		fish:PivotTo(CFrame.lookAt(state.position, state.position + state.direction))
	end
end)
