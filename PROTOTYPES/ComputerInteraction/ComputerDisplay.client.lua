-- FISHKEEPING SIMULATOR
-- PHYSICAL MONITOR DISPLAY + BOOT SEQUENCE + ON-SCREEN MOUSE CURSOR
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- Required objects:
--   Workspace > Computer Model Prototype > Computer > MonitorScreenSurface
--   Workspace > Computer Model Prototype > Chair > Seat
--
-- MonitorScreenSurface is a transparent Part fitted over the monitor's
-- visible screen. Its Orientation is 0,0,0 in the current prototype, so
-- the visible side faces +Z (SurfaceGui Face = Back).
--
-- This is a SurfaceGui attached to the 3D monitor, NOT a fullscreen GUI.
-- Physical mouse movement moves the cursor; physical left-click activates
-- desktop buttons beneath that cursor.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local setup = workspace:WaitForChild("Computer Model Prototype")
local computer = setup:WaitForChild("Computer")
local screenPart = computer:WaitForChild("MonitorScreenSurface")
local chair = setup:WaitForChild("Chair")
local seat = chair:WaitForChild("Seat")

assert(screenPart:IsA("BasePart"), "MonitorScreenSurface must be a BasePart.")

local CANVAS_WIDTH = 1000
local CANVAS_HEIGHT = 600
local CURSOR_SPEED_X = 0.0043
local CURSOR_SPEED_Y = 0.0045

local cursorX = CANVAS_WIDTH * 0.5
local cursorY = CANVAS_HEIGHT * 0.5
local powered = setup:GetAttribute("ComputerPowered") == true
local booting = false
local desktopReady = false
local appOpen = false

local oldDisplay = playerGui:FindFirstChild("ComputerMonitorDisplay")
if oldDisplay then
	oldDisplay:Destroy()
end

local display = Instance.new("SurfaceGui")
display.Name = "ComputerMonitorDisplay"
display.Adornee = screenPart
display.Face = Enum.NormalId.Back
display.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
display.CanvasSize = Vector2.new(CANVAS_WIDTH, CANVAS_HEIGHT)
display.LightInfluence = 0
display.Brightness = 2
display.AlwaysOnTop = true
display.ZOffset = 1
display.Enabled = powered
display.Parent = playerGui

local function make(className, properties, parent)
	local object = Instance.new(className)
	for property, value in pairs(properties) do
		object[property] = value
	end
	object.Parent = parent
	return object
end

local black = Color3.fromRGB(9, 13, 19)
local dark = Color3.fromRGB(18, 27, 38)
local panel = Color3.fromRGB(29, 43, 57)
local blue = Color3.fromRGB(52, 132, 190)
local white = Color3.fromRGB(230, 239, 245)
local muted = Color3.fromRGB(150, 171, 188)

local offScreen = make("Frame", {
	Name = "OffScreen",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(2, 3, 5),
	BorderSizePixel = 0,
}, display)

local bootScreen = make("Frame", {
	Name = "BootScreen",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = black,
	BorderSizePixel = 0,
	Visible = false,
}, display)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.08, 0.34),
	Size = UDim2.fromScale(0.84, 0.13),
	Font = Enum.Font.GothamBold,
	Text = "FISHKEEPING",
	TextColor3 = white,
	TextScaled = true,
}, bootScreen)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.08, 0.48),
	Size = UDim2.fromScale(0.84, 0.06),
	Font = Enum.Font.Gotham,
	Text = "PERSONAL AQUARIUM SYSTEM",
	TextColor3 = muted,
	TextScaled = true,
}, bootScreen)

local bootTrack = make("Frame", {
	Position = UDim2.fromScale(0.36, 0.62),
	Size = UDim2.fromScale(0.28, 0.012),
	BackgroundColor3 = panel,
	BorderSizePixel = 0,
}, bootScreen)

local bootFill = make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = blue,
	BorderSizePixel = 0,
}, bootTrack)

local desktop = make("Frame", {
	Name = "Desktop",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = dark,
	BorderSizePixel = 0,
	Visible = false,
}, display)

local wallpaper = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(22, 58, 77),
	BorderSizePixel = 0,
}, desktop)

make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 76, 96)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 29, 48)),
	}),
	Rotation = 35,
}, wallpaper)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.045, 0.045),
	Size = UDim2.fromScale(0.55, 0.09),
	Font = Enum.Font.GothamBold,
	Text = "Good afternoon.",
	TextColor3 = white,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextScaled = true,
}, desktop)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.047, 0.125),
	Size = UDim2.fromScale(0.55, 0.045),
	Font = Enum.Font.Gotham,
	Text = "Your aquarium workspace is ready.",
	TextColor3 = Color3.fromRGB(190, 213, 224),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextScaled = true,
}, desktop)

local appButton = make("TextButton", {
	Name = "FishkeepingAppButton",
	Position = UDim2.fromScale(0.075, 0.27),
	Size = UDim2.fromScale(0.16, 0.23),
	BackgroundColor3 = Color3.fromRGB(29, 79, 99),
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
}, desktop)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, appButton)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.12, 0.10),
	Size = UDim2.fromScale(0.76, 0.48),
	Font = Enum.Font.GothamBold,
	Text = "AQUA",
	TextColor3 = Color3.fromRGB(133, 220, 222),
	TextScaled = true,
}, appButton)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.05, 0.63),
	Size = UDim2.fromScale(0.90, 0.23),
	Font = Enum.Font.Gotham,
	Text = "Fishkeeping",
	TextColor3 = white,
	TextScaled = true,
}, appButton)

local taskbar = make("Frame", {
	Position = UDim2.fromScale(0, 0.925),
	Size = UDim2.fromScale(1, 0.075),
	BackgroundColor3 = Color3.fromRGB(10, 18, 27),
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
}, desktop)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.025, 0.12),
	Size = UDim2.fromScale(0.35, 0.76),
	Font = Enum.Font.GothamBold,
	Text = "AQUA  |  DESKTOP",
	TextColor3 = white,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextScaled = true,
}, taskbar)

local appWindow = make("Frame", {
	Name = "FishkeepingWindow",
	Position = UDim2.fromScale(0.22, 0.16),
	Size = UDim2.fromScale(0.58, 0.67),
	BackgroundColor3 = Color3.fromRGB(236, 242, 244),
	BorderSizePixel = 0,
	Visible = false,
}, desktop)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, appWindow)

local titleBar = make("Frame", {
	Size = UDim2.fromScale(1, 0.15),
	BackgroundColor3 = Color3.fromRGB(25, 66, 83),
	BorderSizePixel = 0,
}, appWindow)
make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.04, 0.12),
	Size = UDim2.fromScale(0.75, 0.72),
	Font = Enum.Font.GothamBold,
	Text = "Fishkeeping Simulator",
	TextColor3 = white,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextScaled = true,
}, titleBar)

local closeButton = make("TextButton", {
	Position = UDim2.fromScale(0.91, 0.12),
	Size = UDim2.fromScale(0.06, 0.72),
	BackgroundColor3 = Color3.fromRGB(170, 61, 61),
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBold,
	Text = "X",
	TextColor3 = white,
	TextScaled = true,
	AutoButtonColor = false,
}, titleBar)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.07, 0.30),
	Size = UDim2.fromScale(0.86, 0.22),
	Font = Enum.Font.GothamBold,
	Text = "Welcome to your aquarium computer.",
	TextColor3 = Color3.fromRGB(28, 49, 59),
	TextScaled = true,
}, appWindow)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.10, 0.55),
	Size = UDim2.fromScale(0.80, 0.18),
	Font = Enum.Font.Gotham,
	Text = "The desktop is running. More applications will be added here.",
	TextColor3 = Color3.fromRGB(69, 91, 101),
	TextWrapped = true,
	TextScaled = true,
}, appWindow)

local cursor = make("TextLabel", {
	Name = "HardwareCursor",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(cursorX, cursorY),
	Size = UDim2.fromOffset(34, 42),
	AnchorPoint = Vector2.new(0.12, 0.08),
	Font = Enum.Font.GothamBold,
	Text = "➤",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextStrokeColor3 = Color3.fromRGB(12, 22, 30),
	TextStrokeTransparency = 0,
	TextSize = 36,
	Rotation = -25,
	ZIndex = 100,
	Visible = false,
}, desktop)

local function setCursorPosition()
	cursor.Position = UDim2.fromOffset(cursorX, cursorY)
end

local function isInside(guiObject)
	local topLeft = guiObject.AbsolutePosition
	local size = guiObject.AbsoluteSize
	return cursorX >= topLeft.X
		and cursorX <= topLeft.X + size.X
		and cursorY >= topLeft.Y
		and cursorY <= topLeft.Y + size.Y
end

local function updateDesktopVisibility()
	display.Enabled = powered
	offScreen.Visible = not powered
	bootScreen.Visible = powered and booting
	desktop.Visible = powered and desktopReady
end

local function beginBoot()
	if booting or desktopReady then
		return
	end

	powered = true
	booting = true
	desktopReady = false
	cursorX = CANVAS_WIDTH * 0.5
	cursorY = CANVAS_HEIGHT * 0.5
	setCursorPosition()
	updateDesktopVisibility()

	bootFill.Size = UDim2.fromScale(0, 1)
	task.spawn(function()
		local started = os.clock()
		while booting and os.clock() - started < 2.4 do
			local alpha = math.clamp((os.clock() - started) / 2.4, 0, 1)
			bootFill.Size = UDim2.fromScale(alpha, 1)
			task.wait(0.03)
		end
		if powered then
			bootFill.Size = UDim2.fromScale(1, 1)
			booting = false
			desktopReady = true
			cursor.Visible = true
			updateDesktopVisibility()
		end
	end)
end

local function handleDesktopClick()
	if not desktopReady or not cursor.Visible then
		return
	end

	if appWindow.Visible and isInside(closeButton) then
		appWindow.Visible = false
		appOpen = false
		return
	end

	if not appWindow.Visible and isInside(appButton) then
		appWindow.Visible = true
		appOpen = true
	end
end

appButton.MouseEnter:Connect(function()
	appButton.BackgroundColor3 = Color3.fromRGB(42, 105, 125)
end)
appButton.MouseLeave:Connect(function()
	appButton.BackgroundColor3 = Color3.fromRGB(29, 79, 99)
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	if humanoid and humanoid.SeatPart == seat and powered and desktopReady then
		cursorX = math.clamp(cursorX + input.Delta.X / CURSOR_SPEED_X * 0.0043, 8, CANVAS_WIDTH - 8)
		cursorY = math.clamp(cursorY + input.Delta.Y / CURSOR_SPEED_Y * 0.0045, 8, CANVAS_HEIGHT - 8)
		setCursorPosition()
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		and humanoid and humanoid.SeatPart == seat and powered and desktopReady then
		handleDesktopClick()
	end
end)

local function onPowerChanged()
	local newPowered = setup:GetAttribute("ComputerPowered") == true
	if newPowered and not powered then
		beginBoot()
	elseif not newPowered then
		powered = false
		booting = false
		desktopReady = false
		cursor.Visible = false
		appWindow.Visible = false
		appOpen = false
		updateDesktopVisibility()
	end
end

setup:GetAttributeChangedSignal("ComputerPowered"):Connect(onPowerChanged)

if powered then
	beginBoot()
else
	updateDesktopVisibility()
end

local humanoid = (player.Character or player.CharacterAdded:Wait()):WaitForChild("Humanoid")
RunService.RenderStepped:Connect(function()
	if not powered or not desktopReady then
		return
	end
	if humanoid.SeatPart ~= seat then
		cursor.Visible = false
	else
		cursor.Visible = true
	end
end)
