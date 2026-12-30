-- FISHKEEPING SIMULATOR
-- PACKAGE DELIVERY + SERVER-AUTHORITATIVE SHOP WALLET
-- Place this Script in ServerScriptService as PackageDelivery.
--
-- Required Workspace objects:
--   DeliveryBox (Model template)
--   PackageSpawn (invisible BasePart outside the apartment door)
--   PackageStand (BasePart for the 5-gallon tank)
--   PackageFishBowlStand (BasePart for the fishbowl)
--   PackageCameraStand (BasePart for the camera)
--
-- Required ServerStorage models:
--   FishBowl (Model)
--   5GallonFishTank (Model)
--   FishCamera (Model)
--
-- The DeliveryBox template is moved into ServerStorage at runtime. Each accepted
-- purchase queues a delivery. A player must pick up, carry, place, then unbox it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local spawnPart = workspace:WaitForChild("PackageSpawn")
local tankStandPart = workspace:WaitForChild("PackageStand")
local fishBowlStandPart = workspace:WaitForChild("PackageFishBowlStand")
local cameraStandPart = workspace:FindFirstChild("PackageCameraStand") or fishBowlStandPart
local fishStandPart = workspace:FindFirstChild("PackageFishStand")
if not fishStandPart then
	warn("PackageDelivery: PackageFishStand is missing; add it before testing Betta placement.")
end
if not workspace:FindFirstChild("PackageCameraStand") then
	warn("PackageDelivery: PackageCameraStand is missing; camera packages will temporarily use PackageFishBowlStand.")
end
local boxTemplate = workspace:WaitForChild("DeliveryBox")

assert(spawnPart:IsA("BasePart"), "PackageSpawn must be a BasePart.")
assert(tankStandPart:IsA("BasePart"), "PackageStand must be a BasePart.")
assert(fishBowlStandPart:IsA("BasePart"), "PackageFishBowlStand must be a BasePart.")
assert(cameraStandPart:IsA("BasePart"), "Camera delivery stand must be a BasePart.")
if fishStandPart then
	assert(fishStandPart:IsA("BasePart"), "PackageFishStand must be a BasePart.")
end
assert(boxTemplate:IsA("Model"), "DeliveryBox must be a Model.")

local economyRemote = ReplicatedStorage:FindFirstChild("EconomyRemote")
if not economyRemote then
	economyRemote = Instance.new("RemoteFunction")
	economyRemote.Name = "EconomyRemote"
	economyRemote.Parent = ReplicatedStorage
end

local carryRemote = ReplicatedStorage:FindFirstChild("PackageCarryEvent")
if not carryRemote then
	carryRemote = Instance.new("RemoteEvent")
	carryRemote.Name = "PackageCarryEvent"
	carryRemote.Parent = ReplicatedStorage
end

local walletByPlayer = {}
local activeDelivery = {}
local deliveryQueues = {}
local busyByPlayer = {}
local standPrompts = {}

local PRICE_CENTS = {tank = 3999, bowl = 2999, camera = 4999, betta = 1499}
local PRODUCT_NAMES = {tank = "5 Gallon Fish Tank", bowl = "Glass Fish Bowl", camera = "Digital Fish Camera", betta = "Betta Fish"}
local PRODUCT_MODELS = {tank = "5GallonFishTank", bowl = "FishBowl", camera = "FishCamera", betta = "BettaDeliveryBag"}

local templateFolder = ServerStorage:FindFirstChild("DeliveryTemplates")
if not templateFolder then
	templateFolder = Instance.new("Folder")
	templateFolder.Name = "DeliveryTemplates"
	templateFolder.Parent = ServerStorage
end
boxTemplate.Parent = templateFolder

local function getWallet(player)
	local wallet = walletByPlayer[player]
	if not wallet then
		wallet = {
			moneyCents = 10000,
			purchased = {tank = false, bowl = false, camera = false, betta = false},
			lastActivity = "No transactions yet.",
		}
		walletByPlayer[player] = wallet
	end
	return wallet
end

local function copyOwnership(owned)
	return {tank = owned.tank == true, bowl = owned.bowl == true, camera = owned.camera == true, betta = owned.betta == true}
end

local function walletSnapshot(player, success, message)
	local wallet = getWallet(player)
	local delivery = activeDelivery[player]
	local packageAtDoor = delivery ~= nil and
		(delivery.state == "WaitingForPickup" or delivery.state == "PickingUp")
	return {
		success = success,
		message = message,
		moneyCents = wallet.moneyCents,
		purchased = copyOwnership(wallet.purchased),
		lastActivity = wallet.lastActivity,
		packageAtDoor = packageAtDoor,
	}
end

local function setModelAnchored(model, anchored)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = anchored
		end
	end
end

local function getPrimaryPart(model)
	if model.PrimaryPart then return model.PrimaryPart end
	local part = model:FindFirstChildWhichIsA("BasePart", true)
	if part then model.PrimaryPart = part end
	return part
end

local function weldModelInternals(model, primary)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant ~= primary then
			local weld = Instance.new("WeldConstraint")
			weld.Name = "PackageInternalWeld"
			weld.Part0 = primary
			weld.Part1 = descendant
			weld.Parent = primary
		end
	end
end

local function setPrompt(prompt, actionText, holdDuration)
	prompt.ActionText = actionText
	prompt.ObjectText = "Delivery Package"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = holdDuration
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = true
end

local function createPrompt(parent, name, actionText, holdDuration)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	setPrompt(prompt, actionText, holdDuration)
	prompt.Parent = parent
	return prompt
end

local function placeModelOnPart(model, part)
	local _, bounds = model:GetBoundingBox()
	local targetPosition = part.Position + Vector3.new(0, part.Size.Y / 2 + bounds.Y / 2, 0)
	local rotation = model:GetPivot().Rotation
	model:PivotTo(CFrame.new(targetPosition) * rotation)
end

-- The digital camera is a physical pickup, not a tank/bowl stand item.
local heldCameraByPlayer = {}

local function setCameraPromptText(prompt, actionText)
	prompt.ActionText = actionText
	prompt.ObjectText = "Digital Fish Camera"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = true
end

local function getCameraCarryOffset(aiming)
	local offset = aiming and CFrame.new(0, 2.0, -1.65) or CFrame.new(0, 0.9, -1.55)
	return offset
end

local function setCameraCarryPose(cameraModel, root, aiming, existingWeld)
	local primary = getPrimaryPart(cameraModel)
	if not primary then return nil end

	local weld = existingWeld
	if not weld or not weld.Parent then
		weld = Instance.new("Weld")
		weld.Name = "FishCameraCarryWeld"
		weld.Part0 = root
		weld.Part1 = primary
		weld.C1 = CFrame.identity
		weld.Parent = primary
	end

	-- A regular Weld lets aiming adjust the held offset without destroying
	-- and recreating the joint, avoiding a visible snap each time right-click changes.
	weld.C0 = getCameraCarryOffset(aiming)
	return weld
end

local function setupCameraPickup(cameraModel)
	local primary = getPrimaryPart(cameraModel)
	if not primary then
		warn("PackageDelivery: FishCamera has no BasePart to attach its pickup prompt.")
		return
	end

	weldModelInternals(cameraModel, primary)
	local prompt = createPrompt(primary, "FishCameraPickupPrompt", "Pick up", 0.35)
	setCameraPromptText(prompt, "Pick up")

	prompt.Triggered:Connect(function(player)
		for _, heldCamera in pairs(heldCameraByPlayer) do
			if heldCamera.model == cameraModel then return end
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or humanoid.Health <= 0 or not root then return end

		for _, part in ipairs(cameraModel:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = false
				part.CanCollide = false
				part.Massless = true
			end
		end

		local bodyWeld = setCameraCarryPose(cameraModel, root, false)
		if not bodyWeld then return end
		pcall(function() root:SetNetworkOwner(player) end)
		pcall(function() primary:SetNetworkOwner(player) end)

		-- Remove the pickup prompt while carried. Holding E sends the drop request.
		prompt:Destroy()
		heldCameraByPlayer[player] = {
			model = cameraModel,
			weld = bodyWeld,
			aiming = false,
		}
		carryRemote:FireClient(player, "CameraCarryStart", cameraModel)
	end)
end

carryRemote.OnServerEvent:Connect(function(player, action, cameraModel, aiming)
	local held = heldCameraByPlayer[player]
	if not held then return end

	if action == "CameraDrop" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not held.model or not held.model.Parent then return end
		local model = held.model
		local primary = getPrimaryPart(model)
		if held.weld and held.weld.Parent then held.weld:Destroy() end
		heldCameraByPlayer[player] = nil
		model:PivotTo(root.CFrame * CFrame.new(0, -2.35, -2))
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = false
				part.CanCollide = true
				part.Massless = false
			end
		end
		if primary then pcall(function() primary:SetNetworkOwner(nil) end) end
		setupCameraPickup(model)
		carryRemote:FireClient(player, "CameraCarryEnd", model)
		return
	end

	if action ~= "CameraAim" or held.model ~= cameraModel or typeof(aiming) ~= "boolean" then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	held.weld = setCameraCarryPose(cameraModel, root, aiming, held.weld)
	held.aiming = aiming
	pcall(function() root:SetNetworkOwner(player) end)
	local primary = getPrimaryPart(cameraModel)
	if primary then pcall(function() primary:SetNetworkOwner(player) end) end
end)

local function createDefaultBettaBag()
	local bag = Instance.new("Model")
	bag.Name = "BettaDeliveryBag"
	local water = Instance.new("Part")
	water.Name = "BagWater"
	water.Shape = Enum.PartType.Cylinder
	water.Size = Vector3.new(1.05, 0.9, 0.9)
	water.Orientation = Vector3.new(0, 0, 90)
	water.Color = Color3.fromRGB(92, 177, 211)
	water.Material = Enum.Material.Glass
	water.Transparency = 0.42
	water.Anchored = true
	water.CanCollide = false
	water.Parent = bag
	local tie = Instance.new("Part")
	tie.Name = "BagTie"
	tie.Size = Vector3.new(0.28, 0.12, 0.12)
	tie.Color = Color3.fromRGB(230, 225, 205)
	tie.Material = Enum.Material.SmoothPlastic
	tie.Anchored = true
	tie.CanCollide = false
	tie.CFrame = water.CFrame * CFrame.new(0, 0.52, 0)
	tie.Parent = bag
	bag.PrimaryPart = water
	return bag
end
local bagTemplate = ServerStorage:FindFirstChild("BettaDeliveryBag")
if not bagTemplate then
	bagTemplate = createDefaultBettaBag()
	bagTemplate.Parent = ServerStorage
end

local function spawnNextDelivery(player)
	if activeDelivery[player] or busyByPlayer[player] then return end
	local queue = deliveryQueues[player]
	if not queue or #queue == 0 then return end

	local productKey = table.remove(queue, 1)
	local box = boxTemplate:Clone()
	box.Name = "DeliveryBox_" .. player.UserId
	box.Parent = workspace

	local primary = getPrimaryPart(box)
	if not primary then
		warn("PackageDelivery: DeliveryBox needs at least one BasePart.")
		box:Destroy()
		return
	end

	setModelAnchored(box, true)
	box:PivotTo(spawnPart.CFrame)
	local pickupPrompt = createPrompt(primary, "PickUpPackagePrompt", "Pick up", 0.55)

	local delivery = {
		box = box,
		primary = primary,
		productKey = productKey,
		state = "WaitingForPickup",
		pickupPrompt = pickupPrompt,
		standPrompt = nil,
		weld = nil,
		owner = player,
	}
	activeDelivery[player] = delivery

	pickupPrompt.Triggered:Connect(function(triggeringPlayer)
		if triggeringPlayer ~= player or activeDelivery[player] ~= delivery then return end
		if delivery.state ~= "WaitingForPickup" or busyByPlayer[player] then return end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or humanoid.Health <= 0 or not root then return end

		busyByPlayer[player] = true
		pickupPrompt.Enabled = false
		delivery.state = "PickingUp"
		task.wait(0.35)
		if not box.Parent or not root.Parent then
			busyByPlayer[player] = nil
			return
		end

		-- Place the package's actual bounding-box center well in front of the torso.
		-- Aligning the bounds (rather than the model pivot) avoids pivot-offset surprises.
		local boundsCFrame = box:GetBoundingBox()
		local pivotToBounds = box:GetPivot():ToObjectSpace(boundsCFrame)
		local desiredBounds = root.CFrame * CFrame.new(0, 0.05, -1.65)
		box:PivotTo(desiredBounds * pivotToBounds:Inverse())

		for _, descendant in ipairs(box:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = false
				descendant.CanCollide = false
				descendant.Massless = true
			end
		end
		weldModelInternals(box, primary)

		local bodyWeld = Instance.new("WeldConstraint")
		bodyWeld.Name = "PlayerPackageCarryWeld"
		bodyWeld.Part0 = root
		bodyWeld.Part1 = primary
		bodyWeld.Parent = primary
		delivery.weld = bodyWeld
		delivery.state = "Carried"
		busyByPlayer[player] = nil
		carryRemote:FireClient(player, "CarryStart", box)

		delivery.standPrompt = standPrompts[productKey]
		if delivery.standPrompt then
			delivery.standPrompt.Enabled = true
		end
	end)
end

economyRemote.OnServerInvoke = function(player, action, productKey)
	if action == "GetState" then
		return walletSnapshot(player, true, nil)
	end

	if action == "Purchase" then
		if productKey ~= "tank" and productKey ~= "bowl" and productKey ~= "camera" and productKey ~= "betta" then
			return walletSnapshot(player, false, "That product cannot be purchased.")
		end

		-- Lock purchases only while a package is waiting at the front door.
		-- Once it is picked up, the player may order another item; it will queue
		-- until the current package has been unboxed.
		local delivery = activeDelivery[player]
		if delivery and (delivery.state == "WaitingForPickup" or delivery.state == "PickingUp") then
			return walletSnapshot(player, false, "Pick up the package at your front door before ordering anything else.")
		end

		local wallet = getWallet(player)
		local price = PRICE_CENTS[productKey]
		if wallet.purchased[productKey] then
			return walletSnapshot(player, false, "You already purchased this item.")
		end
		if wallet.moneyCents < price then
			return walletSnapshot(player, false, "Not enough money in your account.")
		end

		wallet.moneyCents -= price
		wallet.purchased[productKey] = true
		wallet.lastActivity = "Purchased " .. PRODUCT_NAMES[productKey] .. " (" ..
			string.format("$%d.%02d", math.floor(price / 100), price % 100) .. ")"

		deliveryQueues[player] = deliveryQueues[player] or {}
		table.insert(deliveryQueues[player], productKey)
		task.defer(spawnNextDelivery, player)

		return walletSnapshot(player, true, "Purchase successful. Your package is on its way.")
	end

	return walletSnapshot(player, false, "Unknown shop action.")
end

Players.PlayerRemoving:Connect(function(player)
	local heldCamera = heldCameraByPlayer[player]
	if heldCamera then
		if heldCamera.weld and heldCamera.weld.Parent then heldCamera.weld:Destroy() end
		if heldCamera.model and heldCamera.model.Parent then heldCamera.model:Destroy() end
		heldCameraByPlayer[player] = nil
	end
	local delivery = activeDelivery[player]
	if delivery and delivery.box and delivery.box.Parent then
		delivery.box:Destroy()
	end
	activeDelivery[player] = nil
	deliveryQueues[player] = nil
	busyByPlayer[player] = nil
	walletByPlayer[player] = nil
end)

-- Create a dedicated stand prompt for each product.
-- PackageStand is ONLY for the 5-gallon tank.
-- PackageFishBowlStand is ONLY for the fishbowl.
local standDefinitions = {
	tank = {part = tankStandPart, promptName = "PackageStandPrompt", objectText = "5 Gallon Tank Stand"},
	bowl = {part = fishBowlStandPart, promptName = "PackageFishBowlStandPrompt", objectText = "Fishbowl Stand"},
	camera = {part = cameraStandPart, promptName = "PackageCameraStandPrompt", objectText = "Camera Stand"},
}
if fishStandPart then
	standDefinitions.betta = {part = fishStandPart, promptName = "PackageFishStandPrompt", objectText = "Fish Delivery Stand"}
end

for productKey, definition in pairs(standDefinitions) do
	local part = definition.part
	local prompt = part:FindFirstChild(definition.promptName)
	if prompt and not prompt:IsA("ProximityPrompt") then
		prompt:Destroy()
		prompt = nil
	end
	if not prompt then
		prompt = createPrompt(part, definition.promptName, "Place package", 1.15)
	else
		prompt.Parent = part
		setPrompt(prompt, "Place package", 1.15)
	end

	prompt.ObjectText = definition.objectText
	prompt.Enabled = false
	standPrompts[productKey] = prompt

	prompt.Triggered:Connect(function(player)
		local delivery = activeDelivery[player]
		if not delivery or delivery.productKey ~= productKey or
			delivery.standPrompt ~= prompt or busyByPlayer[player] then
			return
		end

		if delivery.state == "Carried" then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then return end

			busyByPlayer[player] = true
			delivery.state = "Placing"
			carryRemote:FireClient(player, "PlaceBegin", delivery.box)
			task.wait(0.75)

			if delivery.weld then delivery.weld:Destroy() delivery.weld = nil end
			if delivery.box and delivery.box.Parent then
				local _, bounds = delivery.box:GetBoundingBox()
				local targetPosition = part.Position + Vector3.new(0, part.Size.Y / 2 + bounds.Y / 2, 0)
				delivery.box:PivotTo(CFrame.new(targetPosition) * delivery.box:GetPivot().Rotation)
				setModelAnchored(delivery.box, true)
				for _, packagePart in ipairs(delivery.box:GetDescendants()) do
					if packagePart:IsA("BasePart") then
						packagePart.CanCollide = true
						packagePart.Massless = false
					end
				end
				delivery.state = "Placed"
				setPrompt(prompt, "Unbox", 1.15)
				carryRemote:FireClient(player, "Placed", delivery.box)
			end
			busyByPlayer[player] = nil

		elseif delivery.state == "Placed" then
			busyByPlayer[player] = true
			delivery.state = "Unboxing"
			prompt.Enabled = false
			carryRemote:FireClient(player, "UnboxBegin", delivery.box)
			task.wait(0.85)

			local modelName = PRODUCT_MODELS[delivery.productKey]
			local template = ServerStorage:FindFirstChild(modelName)
			if not template or not template:IsA("Model") then
				warn("PackageDelivery: Put a Model named " .. modelName .. " in ServerStorage.")
				delivery.state = "Placed"
				setPrompt(prompt, "Unbox", 1.15)
				prompt.Enabled = true
				busyByPlayer[player] = nil
				carryRemote:FireClient(player, "UnboxFailed")
				return
			end

			local product = template:Clone()
			product.Parent = workspace
			local primary = getPrimaryPart(product)
			if primary then
				setModelAnchored(product, true)
				placeModelOnPart(product, part)
				if delivery.productKey == "camera" then
					setupCameraPickup(product)
				end
			else
				warn("PackageDelivery: " .. modelName .. " has no BasePart.")
				product:Destroy()
			end

			if delivery.box and delivery.box.Parent then delivery.box:Destroy() end
			activeDelivery[player] = nil
			busyByPlayer[player] = nil
			carryRemote:FireClient(player, "Unboxed", product)
			task.delay(1.25, function() spawnNextDelivery(player) end)
		end
	end)
end
