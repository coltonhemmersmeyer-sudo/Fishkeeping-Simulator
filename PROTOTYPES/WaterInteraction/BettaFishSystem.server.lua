-- FISHKEEPING SIMULATOR
-- BETTA BAG RELEASE + SIMPLE TANK-BOUNDED SWIMMING
-- Place this Script in ServerScriptService as BettaFishSystem.
--
-- The delivery script creates a BettaDeliveryBag model at the fish stand.
-- This script adds a Release Fish prompt to that bag. The player must have
-- a WaterFillZone aquarium with some water before releasing the fish.

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local SWIM_SPEED = 1.15
local TURN_SPEED = 2.2
local TARGET_REACH_DISTANCE = 0.35
local MIN_WATER_RATIO = 0.12

local swimmers = {}
local handledBags = {}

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

local function releaseFish(bag, player)
	if not bag or not bag.Parent then return end
	local marker = getNearestWaterZone(bag:GetPivot().Position)
	if not marker then
		warn("BettaFishSystem: Fill an aquarium before releasing the Betta.")
		return
	end
	local tank = marker:FindFirstAncestorOfClass("Model")
	local fish = createBettaFish()
	fish.Parent = tank
	addSwimmer(fish, marker, tank)
	bag:Destroy()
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
		prompt.Name = "ReleaseBettaPrompt"
		prompt.ActionText = "Release fish"
		prompt.ObjectText = "Betta delivery bag"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0.8
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = primary
		prompt.Triggered:Connect(function(player)
			if bag.Parent then
				releaseFish(bag, player)
			end
		end)
	end)
end

for _, child in ipairs(workspace:GetChildren()) do
	setupBag(child)
end
workspace.ChildAdded:Connect(setupBag)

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
