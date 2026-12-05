-- FISHKEEPING SIMULATOR
-- GENERIC PC DESKTOP + BROWSER APP + PHYSICAL MONITOR CURSOR
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- Required:
-- Workspace > Computer Model Prototype > Computer > MonitorScreenSurface
-- Workspace > Computer Model Prototype > Chair > Seat
--
-- SurfaceGui is attached to the physical monitor surface, not the player's screen.
-- The first desktop app is BROWSER. Search text entry works locally; live internet
-- results are not connected in this prototype.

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
local humanoid = (player.Character or player.CharacterAdded:Wait()):WaitForChild("Humanoid")

assert(screenPart:IsA("BasePart"), "MonitorScreenSurface must be a BasePart.")

local WIDTH, HEIGHT = 1000, 600
local cursorX, cursorY = WIDTH * 0.5, HEIGHT * 0.5
local powered = setup:GetAttribute("ComputerPowered") == true
local booting, desktopReady = false, false
local browserOpen = false
local cartCount = 0

local old = playerGui:FindFirstChild("ComputerMonitorDisplay")
if old then old:Destroy() end

local display = Instance.new("SurfaceGui")
display.Name = "ComputerMonitorDisplay"
display.Adornee = screenPart
display.Face = Enum.NormalId.Back
display.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
display.CanvasSize = Vector2.new(WIDTH, HEIGHT)
display.LightInfluence = 0
display.Brightness = 2
display.AlwaysOnTop = false
display.ZOffset = 1
display.Enabled = powered
display.Parent = playerGui

local function make(className, props, parent)
	local object = Instance.new(className)
	for key, value in pairs(props) do object[key] = value end
	object.Parent = parent
	return object
end

local function corner(parent, radius)
	make("UICorner", {CornerRadius = UDim.new(0, radius)}, parent)
end

local C = {
	black = Color3.fromRGB(8, 10, 14),
	navy = Color3.fromRGB(19, 27, 39),
	navy2 = Color3.fromRGB(29, 40, 56),
	blue = Color3.fromRGB(65, 139, 220),
	white = Color3.fromRGB(239, 243, 248),
	muted = Color3.fromRGB(159, 171, 187),
}

local off = make("Frame", {
	Name = "OffScreen", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0,
}, display)

-- Neutral PC startup screen: no aquarium branding.
local boot = make("Frame", {
	Name = "BootScreen", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = C.black, BorderSizePixel = 0, Visible = false,
}, display)

local logo = make("Frame", {
	AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.38),
	Size = UDim2.fromOffset(42,42), BackgroundTransparency = 1,
}, boot)
for i = 1,4 do
	local x = (i-1)%2
	local y = math.floor((i-1)/2)
	make("Frame", {
		Position = UDim2.fromOffset(4+x*18,4+y*18),
		Size = UDim2.fromOffset(15,15),
		BackgroundColor3 = i%2==0 and Color3.fromRGB(105,174,235) or Color3.fromRGB(225,232,242),
		BorderSizePixel = 0,
	}, logo)
end

make("TextLabel", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5,0),
	Position = UDim2.fromScale(0.5,0.48), Size = UDim2.fromScale(0.5,0.07),
	Font = Enum.Font.Gotham, Text = "Starting up",
	TextColor3 = C.white, TextScaled = true,
}, boot)

local bootTrack = make("Frame", {
	AnchorPoint = Vector2.new(0.5,0), Position = UDim2.fromScale(0.5,0.60),
	Size = UDim2.fromScale(0.22,0.009), BackgroundColor3 = C.navy2,
	BorderSizePixel = 0,
}, boot)
local bootFill = make("Frame", {
	Size = UDim2.fromScale(0,1), BackgroundColor3 = C.blue, BorderSizePixel = 0,
}, bootTrack)

-- Desktop
local desktop = make("Frame", {
	Name = "Desktop", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(22,39,62), BorderSizePixel = 0, Visible = false,
}, display)

local wallpaper = make("Frame", {
	Size = UDim2.fromScale(1,1), BorderSizePixel = 0,
	BackgroundColor3 = Color3.fromRGB(25,57,91),
}, desktop)
make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(42,91,139)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(13,25,43)),
	}),
	Rotation = 35,
}, wallpaper)

make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.04,0.04),
	Size = UDim2.fromScale(0.45,0.07), Font = Enum.Font.Gotham,
	Text = " ", TextColor3 = C.white, TextScaled = true,
}, desktop)

-- First desktop shortcut: BROWSER.
local browserShortcut = make("TextButton", {
	Name = "BrowserShortcut", Position = UDim2.fromScale(0.045,0.12),
	Size = UDim2.fromScale(0.105,0.19), BackgroundColor3 = Color3.fromRGB(34,57,82),
	BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "",
	AutoButtonColor = false,
}, desktop)
corner(browserShortcut, 10)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.12,0.07),
	Size = UDim2.fromScale(0.76,0.56), Font = Enum.Font.GothamBold,
	Text = "B", TextColor3 = Color3.fromRGB(130,190,245), TextScaled = true,
}, browserShortcut)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.04,0.68),
	Size = UDim2.fromScale(0.92,0.22), Font = Enum.Font.Gotham,
	Text = "Browser", TextColor3 = C.white, TextScaled = true,
}, browserShortcut)

local taskbar = make("Frame", {
	Name = "Taskbar", Position = UDim2.fromScale(0,0.925),
	Size = UDim2.fromScale(1,0.075), BackgroundColor3 = Color3.fromRGB(12,18,28),
	BackgroundTransparency = 0.08, BorderSizePixel = 0,
}, desktop)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.12),
	Size = UDim2.fromScale(0.25,0.76), Font = Enum.Font.GothamBold,
	Text = "▦", TextColor3 = C.white, TextScaled = true,
}, taskbar)
local taskBrowser = make("TextButton", {
	Position = UDim2.fromScale(0.085,0.12), Size = UDim2.fromScale(0.16,0.76),
	BackgroundColor3 = Color3.fromRGB(38,53,72), BorderSizePixel = 0,
	Text = "Browser", TextColor3 = C.white, Font = Enum.Font.Gotham,
	TextScaled = true, AutoButtonColor = false,
}, taskbar)
corner(taskBrowser, 5)

-- Browser application window, displaying the Shop website.
local browserWindow = make("Frame", {
	Name = "BrowserWindow", Position = UDim2.fromScale(0.12,0.09),
	Size = UDim2.fromScale(0.76,0.79), BackgroundColor3 = Color3.fromRGB(242,245,249),
	BorderSizePixel = 0, Visible = false,
}, desktop)
corner(browserWindow, 9)

local browserTop = make("Frame", {
	Size = UDim2.fromScale(1,0.13), BackgroundColor3 = Color3.fromRGB(225,231,239),
	BorderSizePixel = 0,
}, browserWindow)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.13),
	Size = UDim2.fromScale(0.65,0.72), Font = Enum.Font.GothamBold,
	Text = "Browser", TextColor3 = Color3.fromRGB(42,52,66),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, browserTop)

local close = make("TextButton", {
	Position = UDim2.fromScale(0.92,0.14), Size = UDim2.fromScale(0.055,0.70),
	BackgroundColor3 = Color3.fromRGB(194,69,69), BorderSizePixel = 0,
	Text = "×", TextColor3 = C.white, Font = Enum.Font.GothamBold,
	TextScaled = true, AutoButtonColor = false,
}, browserTop)
corner(close, 5)

local address = make("Frame", {
	Position = UDim2.fromScale(0.025,0.16), Size = UDim2.fromScale(0.95,0.105),
	BackgroundColor3 = Color3.fromRGB(229,234,241), BorderSizePixel = 0,
}, browserWindow)
corner(address, 7)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.12),
	Size = UDim2.fromScale(0.12,0.76), Font = Enum.Font.Gotham,
	Text = "⌕", TextColor3 = Color3.fromRGB(100,112,128), TextScaled = true,
}, address)
local addressText = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.13,0.12),
	Size = UDim2.fromScale(0.82,0.76), Font = Enum.Font.Gotham,
	Text = "browser://shop", TextColor3 = Color3.fromRGB(73,85,101),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, address)

local shopWebsite = make("Frame", {
	Name = "ShopWebsite", Position = UDim2.fromScale(0,0.30),
	Size = UDim2.fromScale(1,0.70), BackgroundColor3 = Color3.fromRGB(248,250,252),
	BorderSizePixel = 0,
}, browserWindow)

make("TextLabel", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5,0),
	Position = UDim2.fromScale(0.5,0.16), Size = UDim2.fromScale(0.8,0.17),
	Font = Enum.Font.GothamBold, Text = "Shop",
	TextColor3 = Color3.fromRGB(47,91,139), TextScaled = true,
}, shopWebsite)
make("TextLabel", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5,0),
	Position = UDim2.fromScale(0.5,0.33), Size = UDim2.fromScale(0.8,0.07),
	Font = Enum.Font.Gotham, Text = "Browse products for everyday life.",
	TextColor3 = Color3.fromRGB(100,112,128), TextScaled = true,
}, shopWebsite)

local searchBox = make("TextBox", {
	Name = "SearchBox", AnchorPoint = Vector2.new(0.5,0),
	Position = UDim2.fromScale(0.5,0.47), Size = UDim2.fromScale(0.62,0.12),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
	Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Search products",
	PlaceholderColor3 = Color3.fromRGB(135,146,160), TextColor3 = Color3.fromRGB(40,50,63),
	TextSize = 20, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
}, shopWebsite)
corner(searchBox, 18)
make("UIPadding", {PaddingLeft = UDim.new(0,18), PaddingRight = UDim.new(0,12)}, searchBox)

local searchButton = make("TextButton", {
	AnchorPoint = Vector2.new(0.5,0), Position = UDim2.fromScale(0.5,0.65),
	Size = UDim2.fromScale(0.19,0.11), BackgroundColor3 = Color3.fromRGB(55,112,174),
	BorderSizePixel = 0, Text = "Search", TextColor3 = C.white,
	Font = Enum.Font.Gotham, TextScaled = true, AutoButtonColor = false,
}, shopWebsite)
corner(searchButton, 7)

local resultPanel = make("Frame", {
	Name = "ProductResults", Position = UDim2.fromScale(0.07,0.80),
	Size = UDim2.fromScale(0.86,0.15), BackgroundColor3 = Color3.fromRGB(235,240,246),
	BorderSizePixel = 0, Visible = false,
}, shopWebsite)
corner(resultPanel, 6)
local resultText = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.08),
	Size = UDim2.fromScale(0.68,0.84), Font = Enum.Font.Gotham,
	Text = "", TextColor3 = Color3.fromRGB(70,82,98),
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	TextScaled = true,
}, resultPanel)
local addToCartButton = make("TextButton", {
	Position = UDim2.fromScale(0.73,0.20), Size = UDim2.fromScale(0.24,0.60),
	BackgroundColor3 = Color3.fromRGB(55,132,91), BorderSizePixel = 0,
	Text = "Add to cart", TextColor3 = C.white, Font = Enum.Font.GothamBold,
	TextScaled = true, AutoButtonColor = false,
}, resultPanel)
corner(addToCartButton, 6)
local cartLabel = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.70,0.14),
	Size = UDim2.fromScale(0.27,0.68), Font = Enum.Font.GothamBold,
	Text = "Cart: 0", TextColor3 = Color3.fromRGB(42,52,66),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right,
}, browserTop)

local function showSearch()
	local query = string.gsub(searchBox.Text, "^%s*(.-)%s*$", "%1")
	if query == "" then return end
	addressText.Text = "browser://shop/search/" .. query
	resultText.Text = "Results for: " .. query .. "\n\nEveryday Desk Lamp  $24.99\nWireless Headphones  $39.99\nDesk Organizer  $14.50"
	resultPanel.Visible = true
end
searchButton.Activated:Connect(showSearch)
searchBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then showSearch() end
end)

-- Cursor is part of the monitor's SurfaceGui.
local cursor = make("TextLabel", {
	Name = "HardwareCursor", Position = UDim2.fromOffset(cursorX,cursorY),
	Size = UDim2.fromOffset(30,38), AnchorPoint = Vector2.new(0.08,0.06),
	BackgroundTransparency = 1, Font = Enum.Font.ArialBold, Text = "↖",
	TextColor3 = Color3.new(1,1,1), TextStrokeColor3 = Color3.fromRGB(10,15,22),
	TextStrokeTransparency = 0, TextSize = 30, Rotation = -18,
	ZIndex = 100, Visible = false,
}, desktop)

local function setCursor()
	cursor.Position = UDim2.fromOffset(cursorX,cursorY)
end

local function inside(gui)
	-- Convert the GUI's rendered screen-pixel bounds back into the
	-- SurfaceGui's fixed 1000x600 canvas coordinates.
	local rootPosition = desktop.AbsolutePosition
	local rootSize = desktop.AbsoluteSize
	if rootSize.X <= 0 or rootSize.Y <= 0 then return false end

	local p, s = gui.AbsolutePosition, gui.AbsoluteSize
	local left = (p.X - rootPosition.X) / rootSize.X * WIDTH
	local top = (p.Y - rootPosition.Y) / rootSize.Y * HEIGHT
	local right = left + s.X / rootSize.X * WIDTH
	local bottom = top + s.Y / rootSize.Y * HEIGHT

	return cursorX >= left and cursorX <= right
		and cursorY >= top and cursorY <= bottom
end

local function setVisible()
	display.Enabled = powered
	off.Visible = not powered
	boot.Visible = powered and booting
	desktop.Visible = powered and desktopReady
end

local function bootPC()
	if booting or desktopReady then return end
	powered, booting, desktopReady = true, true, false
	cursorX, cursorY = WIDTH*0.5, HEIGHT*0.5
	setCursor()
	setVisible()
	bootFill.Size = UDim2.fromScale(0,1)
	task.spawn(function()
		local start = os.clock()
		while booting and os.clock()-start < 2.8 do
			bootFill.Size = UDim2.fromScale(math.clamp((os.clock()-start)/2.8,0,1),1)
			task.wait(0.03)
		end
		if powered then
			bootFill.Size = UDim2.fromScale(1,1)
			booting, desktopReady = false, true
			setVisible()
			cursor.Visible = humanoid.SeatPart == seat
		end
	end)
end

local function openBrowser()
	if not desktopReady then return end
	browserWindow.Visible = true
	browserOpen = true
end

local function clickAtCursor()
	if not desktopReady or not cursor.Visible then return end

	if browserWindow.Visible then
		if inside(close) then
			browserWindow.Visible = false
			browserOpen = false
			searchBox:ReleaseFocus()
		elseif inside(searchBox) then
			searchBox:CaptureFocus()
		elseif inside(searchButton) then
			showSearch()
			searchBox:ReleaseFocus()
		elseif inside(addToCartButton) and resultPanel.Visible then
			cartCount += 1
			cartLabel.Text = "Cart: " .. tostring(cartCount)
		end
	else
		if inside(browserShortcut) or inside(taskBrowser) then
			openBrowser()
		end
	end
end

browserShortcut.MouseEnter:Connect(function()
	browserShortcut.BackgroundColor3 = Color3.fromRGB(55,83,115)
end)
browserShortcut.MouseLeave:Connect(function()
	browserShortcut.BackgroundColor3 = Color3.fromRGB(34,57,82)
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement
		and humanoid.SeatPart == seat and powered and desktopReady then
		cursorX = math.clamp(cursorX + input.Delta.X*2, 5, WIDTH-5)
		cursorY = math.clamp(cursorY + input.Delta.Y*2, 5, HEIGHT-5)
		setCursor()
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		and humanoid.SeatPart == seat and powered and desktopReady then
		clickAtCursor()
	end
end)

setup:GetAttributeChangedSignal("ComputerPowered"):Connect(function()
	local state = setup:GetAttribute("ComputerPowered") == true
	if state and not powered then
		bootPC()
	elseif not state then
		powered, booting, desktopReady = false, false, false
		browserWindow.Visible = false
		browserOpen = false
		cursor.Visible = false
		searchBox:ReleaseFocus()
		setVisible()
	end
end)

if powered then bootPC() else setVisible() end

RunService.RenderStepped:Connect(function()
	if not powered or not desktopReady then return end
	cursor.Visible = humanoid.SeatPart == seat
end)
