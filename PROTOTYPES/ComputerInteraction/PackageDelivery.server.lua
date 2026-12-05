-- FISHKEEPING SIMULATOR
-- PACKAGE DELIVERY + SERVER-AUTHORITATIVE SHOP WALLET
-- Place this Script in ServerScriptService as PackageDelivery.
--
-- Required Workspace objects:
--   DeliveryBox (Model template)
--   PackageSpawn (invisible BasePart outside the apartment door)
--   PackageStand (BasePart where the package is placed)
--
-- Required ServerStorage models:
--   FishBowl (Model)
--   5GallonFishTank (Model)
--
-- The DeliveryBox template is moved into ServerStorage at runtime. Each accepted
-- purchase queues a delivery. A player must pick up, carry, place, then unbox it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local spawnPart = workspace:WaitForChild("PackageSpawn")
local standPart = workspace:WaitForChild("PackageStand")
local boxTemplate = workspace:WaitForChild("DeliveryBox")

assert(spawnPart:IsA("BasePart"), "PackageSpawn must be a BasePart.")
assert(standPart:IsA("BasePart"), "PackageStand must be a BasePart.")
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

local PRICE_CENTS = {tank = 3999, bowl = 2999}
local PRODUCT_NAMES = {tank = "5 Gallon Fish Tank", bowl = "Glass Fish Bowl"}
local PRODUCT_MODELS = {tank = "5GallonFishTank", bowl = "FishBowl"}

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
			purchased = {tank = false, bowl = false},
			lastActivity = "No transactions yet.",
		}
		walletByPlayer[player] = wallet
	end
	return wallet
end

local function copyOwnership(owned)
	return {tank = owned.tank == true, bowl = owned.bowl == true}
end

local function walletSnapshot(player, success, message)
	local wallet = getWallet(player)
	return {
		success = success,
		message = message,
		moneyCents = wallet.moneyCents,
		purchased = copyOwnership(wallet.purchased),
		lastActivity = wallet.lastActivity,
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
	prompt.MaxActivationDistance = 9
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
		local rightHand = character and character:FindFirstChild("RightHand")
		if not humanoid or humanoid.Health <= 0 or not rightHand then return end

		busyByPlayer[player] = true
		pickupPrompt.Enabled = false
		delivery.state = "PickingUp"
		carryRemote:FireClient(player, "PickupBegin", box)

		task.wait(0.65)
		if not box.Parent or not rightHand.Parent then
			busyByPlayer[player] = nil
			return
		end

		local oldPivot = box:GetPivot()
		local primaryOffset = oldPivot:ToObjectSpace(primary.CFrame)
		local desiredPrimary = rightHand.CFrame
			* CFrame.new(0, -0.12, -0.62)
			* CFrame.Angles(0, math.rad(90), 0)
		box:PivotTo(desiredPrimary * primaryOffset:Inverse())

		for _, descendant in ipairs(box:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = false
				descendant.CanCollide = false
				descendant.Massless = true
			end
		end
		weldModelInternals(box, primary)

		local handWeld = Instance.new("WeldConstraint")
		handWeld.Name = "PlayerPackageGrip"
		handWeld.Part0 = rightHand
		handWeld.Part1 = primary
		handWeld.Parent = primary
		delivery.weld = handWeld
		delivery.state = "Carried"
		busyByPlayer[player] = nil
		carryRemote:FireClient(player, "CarryStart", box)

		local standPrompt = standPart:FindFirstChild("PackageStandPrompt")
		if not standPrompt then
			standPrompt = createPrompt(standPart, "PackageStandPrompt", "Place package", 1.15)
		end
		standPrompt.ObjectText = "Package Stand"
		delivery.standPrompt = standPrompt
		standPrompt.Enabled = true
	end)

	-- A single shared stand prompt is routed to the player who currently owns a carried package.
	local standPrompt = standPart:FindFirstChild("PackageStandPrompt")
	if not standPrompt then
		standPrompt = createPrompt(standPart, "PackageStandPrompt", "Place package", 1.15)
		standPrompt.Enabled = false
		standPrompt.Triggered:Connect(function(triggeringPlayer)
			local current = activeDelivery[triggeringPlayer]
			if not current or current.state ~= "Carried" or busyByPlayer[triggeringPlayer] then
				if current and current.state == "Placed" then
					-- handled by the placed-state branch below
				else
					return
				end
			end

			local owner = triggeringPlayer
			current = activeDelivery[owner]
			if not current or current.standPrompt ~= standPrompt then return end

			if current.state == "Carried" then
				local character = owner.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not humanoid or humanoid.Health <= 0 then return end

				busyByPlayer[owner] = true
				current.state = "Placing"
				carryRemote:FireClient(owner, "PlaceBegin", current.box)
				task.wait(0.75)

				if current.weld then current.weld:Destroy() current.weld = nil end
				if current.box and current.box.Parent then
					local _, bounds = current.box:GetBoundingBox()
					local targetPosition = standPart.Position
						+ Vector3.new(0, standPart.Size.Y / 2 + bounds.Y / 2, 0)
					local targetPivot = CFrame.new(targetPosition) * current.box:GetPivot().Rotation
					current.box:PivotTo(targetPivot)
					setModelAnchored(current.box, true)
					for _, descendant in ipairs(current.box:GetDescendants()) do
						if descendant:IsA("BasePart") then
							descendant.CanCollide = true
							descendant.Massless = false
						end
					end
					current.state = "Placed"
					setPrompt(standPrompt, "Unbox", 1.15)
					carryRemote:FireClient(owner, "Placed", current.box)
				end
				busyByPlayer[owner] = nil
			elseif current.state == "Placed" then
				busyByPlayer[owner] = true
				current.state = "Unboxing"
				standPrompt.Enabled = false
				carryRemote:FireClient(owner, "UnboxBegin", current.box)
				task.wait(0.85)

				local modelName = PRODUCT_MODELS[current.productKey]
				local productTemplate = ServerStorage:FindFirstChild(modelName)
				if not productTemplate or not productTemplate:IsA("Model") then
					warn("PackageDelivery: Put a Model named " .. modelName .. " in ServerStorage.")
					current.state = "Placed"
					setPrompt(standPrompt, "Unbox", 1.15)
					standPrompt.Enabled = true
					busyByPlayer[owner] = nil
					carryRemote:FireClient(owner, "UnboxFailed")
					return
				end

				local product = productTemplate:Clone()
				product.Name = modelName
				product.Parent = workspace
				local productPrimary = getPrimaryPart(product)
				if not productPrimary then
					warn("PackageDelivery: " .. modelName .. " needs at least one BasePart.")
					product:Destroy()
				else
					setModelAnchored(product, true)
					placeModelOnPart(product, standPart)
				end

				if current.box and current.box.Parent then current.box:Destroy() end
				activeDelivery[owner] = nil
				busyByPlayer[owner] = nil
				carryRemote:FireClient(owner, "Unboxed", product)
				task.delay(1.25, function()
					spawnNextDelivery(owner)
				end)
			end
		end)
	end
end

economyRemote.OnServerInvoke = function(player, action, productKey)
	if action == "GetState" then
		return walletSnapshot(player, true, nil)
	end

	if action == "Purchase" then
		if productKey ~= "tank" and productKey ~= "bowl" then
			return walletSnapshot(player, false, "That product cannot be purchased.")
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
	local delivery = activeDelivery[player]
	if delivery and delivery.box and delivery.box.Parent then
		delivery.box:Destroy()
	end
	activeDelivery[player] = nil
	deliveryQueues[player] = nil
	busyByPlayer[player] = nil
	walletByPlayer[player] = nil
end)

-- Set the shared stand prompt's default text and keep it disabled until a delivery arrives.
local standPrompt = standPart:FindFirstChild("PackageStandPrompt")
if not standPrompt then
	standPrompt = createPrompt(standPart, "PackageStandPrompt", "Place package", 1.15)
	standPrompt.Enabled = false
end

-- Connect the stand prompt once, outside individual deliveries.
if not standPrompt:GetAttribute("PackagePromptConnected") then
	standPrompt:SetAttribute("PackagePromptConnected", true)
	standPrompt.Triggered:Connect(function(player)
		local delivery = activeDelivery[player]
		if not delivery or delivery.standPrompt ~= standPrompt or busyByPlayer[player] then return end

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
				local targetPosition = standPart.Position + Vector3.new(0, standPart.Size.Y/2 + bounds.Y/2, 0)
				delivery.box:PivotTo(CFrame.new(targetPosition) * delivery.box:GetPivot().Rotation)
				setModelAnchored(delivery.box, true)
				for _, part in ipairs(delivery.box:GetDescendants()) do
					if part:IsA("BasePart") then part.CanCollide = true part.Massless = false end
				end
				delivery.state = "Placed"
				setPrompt(standPrompt, "Unbox", 1.15)
				carryRemote:FireClient(player, "Placed", delivery.box)
			end
			busyByPlayer[player] = nil
		elseif delivery.state == "Placed" then
			busyByPlayer[player] = true
			delivery.state = "Unboxing"
			standPrompt.Enabled = false
			carryRemote:FireClient(player, "UnboxBegin", delivery.box)
			task.wait(0.85)

			local modelName = PRODUCT_MODELS[delivery.productKey]
			local template = ServerStorage:FindFirstChild(modelName)
			if not template or not template:IsA("Model") then
				warn("PackageDelivery: Put a Model named " .. modelName .. " in ServerStorage.")
				delivery.state = "Placed"
				setPrompt(standPrompt, "Unbox", 1.15)
				standPrompt.Enabled = true
				busyByPlayer[player] = nil
				carryRemote:FireClient(player, "UnboxFailed")
				return
			end

			local product = template:Clone()
			product.Parent = workspace
			local primary = getPrimaryPart(product)
			if primary then
				setModelAnchored(product, true)
				placeModelOnPart(product, standPart)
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

setPrompt(standPrompt, "Place package", 1.15)
standPrompt.Enabled = false
