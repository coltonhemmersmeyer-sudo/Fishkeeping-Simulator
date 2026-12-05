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

-- Browser application. It opens on a neutral web-search homepage.
-- The player searches for "Shop", clicks the result, and then visits the Shop site.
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
	Text = "Browser", TextColor3 = Color3.fromRGB(0,0,0),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, browserTop)

local maximized = false
local normalBrowserPosition = UDim2.fromScale(0.12,0.09)
local normalBrowserSize = UDim2.fromScale(0.76,0.79)
local maximize = make("TextButton", {
	Position = UDim2.fromScale(0.84,0.14), Size = UDim2.fromScale(0.055,0.70),
	BackgroundColor3 = Color3.fromRGB(205,214,225), BorderSizePixel = 0,
	Text = "□", TextColor3 = Color3.fromRGB(0,0,0), Font = Enum.Font.GothamBold,
	TextScaled = true, AutoButtonColor = false,
}, browserTop)
corner(maximize, 5)
local close = make("TextButton", {
	Position = UDim2.fromScale(0.92,0.14), Size = UDim2.fromScale(0.055,0.70),
	BackgroundColor3 = Color3.fromRGB(194,69,69), BorderSizePixel = 0,
	Text = "×", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold,
	TextScaled = true, AutoButtonColor = false,
}, browserTop)

maximize.Activated:Connect(function()
	maximized = not maximized
	if maximized then
		browserWindow.Position = UDim2.fromScale(0.015,0.015)
		browserWindow.Size = UDim2.fromScale(0.97,0.90)
		maximize.Text = "❐"
	else
		browserWindow.Position = normalBrowserPosition
		browserWindow.Size = normalBrowserSize
		maximize.Text = "□"
	end
end)

local address = make("Frame", {
	Position = UDim2.fromScale(0.025,0.16), Size = UDim2.fromScale(0.95,0.105),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
}, browserWindow)
corner(address, 7)
local addressText = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.12),
	Size = UDim2.fromScale(0.94,0.76), Font = Enum.Font.Gotham,
	Text = "https://search.local", TextColor3 = Color3.fromRGB(0,0,0),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, address)

local pageArea = make("Frame", {
	Name = "WebPage", Position = UDim2.fromScale(0,0.30),
	Size = UDim2.fromScale(1,0.70), BackgroundColor3 = Color3.fromRGB(255,255,255),
	BorderSizePixel = 0,
}, browserWindow)

local searchHome = make("Frame", {
	Name = "SearchHome", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
}, pageArea)
local logoColors = {
	Color3.fromRGB(66,133,244), Color3.fromRGB(234,67,53),
	Color3.fromRGB(251,188,5), Color3.fromRGB(66,133,244),
	Color3.fromRGB(52,168,83), Color3.fromRGB(234,67,53),
}
local logoLetters = {"S","e","a","r","c","h"}
for i, letter in ipairs(logoLetters) do
	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.29 + (i-1)*0.071,0.18),
		Size = UDim2.fromScale(0.075,0.20),
		Font = Enum.Font.GothamBold, Text = letter,
		TextColor3 = logoColors[i], TextScaled = true,
	}, searchHome)
end
local webSearchBox = make("TextBox", {
	Name = "WebSearchBox", AnchorPoint = Vector2.new(0.5,0),
	Position = UDim2.fromScale(0.5,0.43), Size = UDim2.fromScale(0.66,0.13),
	BackgroundColor3 = Color3.fromRGB(248,250,252), BorderSizePixel = 0,
	Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Search the web",
	PlaceholderColor3 = Color3.fromRGB(0,0,0), TextColor3 = Color3.fromRGB(0,0,0),
	TextSize = 22, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
}, searchHome)
corner(webSearchBox, 22)
make("UIStroke", {Color = Color3.fromRGB(218,223,230), Thickness = 1.5}, webSearchBox)
make("UIPadding", {PaddingLeft = UDim.new(0,18), PaddingRight = UDim.new(0,12)}, webSearchBox)
local webSearchButton = make("TextButton", {
	AnchorPoint = Vector2.new(0.5,0), Position = UDim2.fromScale(0.5,0.62),
	Size = UDim2.fromScale(0.18,0.12), BackgroundColor3 = Color3.fromRGB(65,111,164),
	BorderSizePixel = 0, Text = "Search", TextColor3 = Color3.new(1,1,1),
	Font = Enum.Font.Gotham, TextScaled = true, AutoButtonColor = false,
}, searchHome)
corner(webSearchButton, 7)

local searchResults = make("Frame", {
	Name = "SearchResults", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0, Visible = false,
}, pageArea)
local resultsQuery = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.055,0.04),
	Size = UDim2.fromScale(0.88,0.09), Font = Enum.Font.Gotham,
	Text = "Search results", TextColor3 = Color3.fromRGB(0,0,0),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, searchResults)
local didYouMean = make("TextButton", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.055,0.125),
	Size = UDim2.fromScale(0.88,0.075), Font = Enum.Font.Gotham,
	Text = "", TextColor3 = Color3.fromRGB(0,0,0),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
	Visible = false, AutoButtonColor = false,
}, searchResults)
local shopResult = make("TextButton", {
	Position = UDim2.fromScale(0.055,0.23), Size = UDim2.fromScale(0.88,0.25),
	BackgroundColor3 = Color3.fromRGB(248,250,252), BorderSizePixel = 0,
	Text = "", AutoButtonColor = false,
}, searchResults)
corner(shopResult, 7)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.08),
	Size = UDim2.fromScale(0.94,0.34), Font = Enum.Font.Gotham,
	Text = "shop.local", TextColor3 = Color3.fromRGB(52,168,83),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, shopResult)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.43),
	Size = UDim2.fromScale(0.94,0.43), Font = Enum.Font.GothamBold,
	Text = "Shop - Everyday products", TextColor3 = Color3.fromRGB(45,102,165),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, shopResult)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.055,0.50),
	Size = UDim2.fromScale(0.88,0.13), Font = Enum.Font.Gotham,
	Text = "Browse useful products for your home, desk, and everyday life.",
	TextColor3 = Color3.fromRGB(0,0,0), TextXAlignment = Enum.TextXAlignment.Left,
	TextScaled = true,
}, searchResults)

local shopWebsite = make("Frame", {
	Name = "ShopWebsite", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(248,250,252), BorderSizePixel = 0, Visible = false,
}, pageArea)
local shopBanner = make("Frame", {
	Size = UDim2.fromScale(1,0.36), BackgroundColor3 = Color3.fromRGB(43,112,190),
	BorderSizePixel = 0,
}, shopWebsite)
make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(53,145,210)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(91,105,208)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(167,91,190)),
	}), Rotation = 0,
}, shopBanner)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.06,0.13),
	Size = UDim2.fromScale(0.50,0.42), Font = Enum.Font.GothamBold,
	Text = "Shop", TextColor3 = Color3.new(1,1,1), TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left,
}, shopBanner)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.06,0.57),
	Size = UDim2.fromScale(0.75,0.23), Font = Enum.Font.Gotham,
	Text = "Find something useful today.", TextColor3 = Color3.fromRGB(244,247,255),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
}, shopBanner)

local shopSearchBox = make("TextBox", {
	Name = "ShopSearchBox", AnchorPoint = Vector2.new(0.5,0),
	Position = UDim2.fromScale(0.5,0.40), Size = UDim2.fromScale(0.62,0.12),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
	Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Search products",
	PlaceholderColor3 = Color3.fromRGB(0,0,0), TextColor3 = Color3.fromRGB(0,0,0),
	TextSize = 20, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
}, shopWebsite)
corner(shopSearchBox, 12)
make("UIPadding", {PaddingLeft = UDim.new(0,18), PaddingRight = UDim.new(0,12)}, shopSearchBox)

local productGrid = make("ScrollingFrame", {
	Name = "ProductGrid", Position = UDim2.fromScale(0.035,0.56),
	Size = UDim2.fromScale(0.93,0.40), BackgroundTransparency = 1,
	BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0,1050),
	ScrollBarThickness = 12, ScrollBarImageColor3 = Color3.fromRGB(90,110,145),
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, shopWebsite)
local productData = {
	{name = "Desk Lamp", price = "$24.99", art = "💡", color = Color3.fromRGB(255,225,156), accent = Color3.fromRGB(197,128,32), detail = "Adjustable light for your desk"},
	{name = "Headphones", price = "$39.99", art = "🎧", color = Color3.fromRGB(194,222,255), accent = Color3.fromRGB(55,112,174), detail = "Comfortable everyday headphones"},
	{name = "Desk Organizer", price = "$14.50", art = "🗂️", color = Color3.fromRGB(205,239,218), accent = Color3.fromRGB(48,139,91), detail = "Keep your workspace tidy"},
	{name = "Travel Backpack", price = "$32.00", art = "🎒", color = Color3.fromRGB(255,207,218), accent = Color3.fromRGB(174,73,111), detail = "Room for school and daily essentials"},
	{name = "Water Bottle", price = "$12.99", art = "🧴", color = Color3.fromRGB(197,238,239), accent = Color3.fromRGB(35,132,145), detail = "Reusable bottle for everyday use"},
	{name = "Desk Clock", price = "$18.75", art = "⏰", color = Color3.fromRGB(229,213,255), accent = Color3.fromRGB(116,76,174), detail = "A simple clock for your desk"},
	{name = "Notebook Set", price = "$9.99", art = "📚", color = Color3.fromRGB(255,229,190), accent = Color3.fromRGB(176,111,42), detail = "Colorful notebooks for notes and plans"},
	{name = "Mini Plant", price = "$16.25", art = "🪴", color = Color3.fromRGB(207,239,194), accent = Color3.fromRGB(74,135,59), detail = "A little greenery for your room"},
}
for i, product in ipairs(productData) do
	local card = make("Frame", {
		Position = UDim2.fromOffset(0,(i-1)*126), Size = UDim2.new(1,-14,0,112),
		BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
	}, productGrid)
	corner(card, 9)
	make("UIStroke", {Color = Color3.fromRGB(224,229,236), Thickness = 1}, card)
	local artPanel = make("Frame", {
		Position = UDim2.fromScale(0.015,0.08), Size = UDim2.fromScale(0.19,0.84),
		BackgroundColor3 = product.color, BorderSizePixel = 0,
	}, card)
	corner(artPanel, 8)
	make("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1,1),
		Font = Enum.Font.Gotham, Text = product.art, TextScaled = true,
	}, artPanel)
	make("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromScale(0.23,0.16),
		Size = UDim2.fromScale(0.73,0.25), Font = Enum.Font.GothamBold,
		Text = product.name, TextColor3 = Color3.fromRGB(0,0,0),
		TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
	make("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromScale(0.23,0.45),
		Size = UDim2.fromScale(0.73,0.19), Font = Enum.Font.Gotham,
		Text = product.detail, TextColor3 = Color3.fromRGB(0,0,0),
		TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
	make("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromScale(0.23,0.70),
		Size = UDim2.fromScale(0.73,0.20), Font = Enum.Font.GothamBold,
		Text = product.price, TextColor3 = product.accent,
		TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
end

local function submitWebSearch()
	local query = string.gsub(webSearchBox.Text, "^%s*(.-)%s*$", "%1")
	if query == "" then return end
	resultsQuery.Text = 'Search results for "' .. query .. '"'
	local normalized = string.lower(query):gsub("%s+", "")
	local typo = normalized == "shof" or normalized == "shpo" or normalized == "shp"
	didYouMean.Visible = typo
	if typo then
		didYouMean.Text = "Did you mean: Shop?"
	else
		didYouMean.Text = ""
	end
	addressText.Text = "https://search.local/?q=" .. query
	searchHome.Visible = false
	shopWebsite.Visible = false
	searchResults.Visible = true
end
webSearchButton.Activated:Connect(submitWebSearch)
webSearchBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		submitWebSearch()
		webSearchBox:ReleaseFocus()
	end
end)
didYouMean.Activated:Connect(function()
	webSearchBox.Text = "Shop"
	submitWebSearch()
end)

local function openShopResult()
	searchResults.Visible = false
	searchHome.Visible = false
	shopWebsite.Visible = true
	addressText.Text = "https://shop.local"
end
shopResult.Activated:Connect(openShopResult)

local function submitShopSearch()
	local query = string.gsub(shopSearchBox.Text, "^%s*(.-)%s*$", "%1")
	if query ~= "" then shopSearchBox.Text = query end
end
shopSearchBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		submitShopSearch()
		shopSearchBox:ReleaseFocus()
	end
end)

local function resetBrowserPage()
	searchHome.Visible = true
	searchResults.Visible = false
	shopWebsite.Visible = false
	webSearchBox.Text = ""
	shopSearchBox.Text = ""
	resultsQuery.Text = "Search results"
	didYouMean.Text = ""
	didYouMean.Visible = false
	addressText.Text = "https://search.local"
	productGrid.CanvasPosition = Vector2.new(0,0)
	maximized = false
	browserWindow.Position = normalBrowserPosition
	browserWindow.Size = normalBrowserSize
	maximize.Text = "□"
end

-- Cursor is part of the monitor's SurfaceGui.
local cursor = make("TextLabel", {
	Name = "HardwareCursor", Position = UDim2.fromOffset(cursorX,cursorY),
	Size = UDim2.fromOffset(40,50), AnchorPoint = Vector2.new(0.08,0.06),
	BackgroundTransparency = 1, Font = Enum.Font.ArialBold, Text = "↖",
	TextColor3 = Color3.new(1,1,1), TextStrokeColor3 = Color3.fromRGB(10,15,22),
	TextStrokeTransparency = 0, TextSize = 40, Rotation = -18,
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
	resetBrowserPage()
	browserWindow.Visible = true
	browserOpen = true
end

local function clickAtCursor()
	if not desktopReady or not cursor.Visible then return end

	if browserWindow.Visible then
		if inside(maximize) then
			maximize:Activate()
		elseif inside(close) then
			browserWindow.Visible = false
			browserOpen = false
			resetBrowserPage()
			webSearchBox:ReleaseFocus()
			shopSearchBox:ReleaseFocus()
		elseif inside(webSearchBox) then
			webSearchBox:CaptureFocus()
		elseif inside(webSearchButton) then
			submitWebSearch()
			webSearchBox:ReleaseFocus()
		elseif inside(shopResult) and searchResults.Visible then
			openShopResult()
			webSearchBox:ReleaseFocus()
		elseif inside(shopSearchBox) and shopWebsite.Visible then
			shopSearchBox:CaptureFocus()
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
	if input.UserInputType == Enum.UserInputType.MouseWheel
		and browserWindow.Visible and shopWebsite.Visible then
		local scrollAmount = input.Position.Z * 110
		local maxScroll = math.max(0, productGrid.AbsoluteCanvasSize.Y - productGrid.AbsoluteSize.Y)
		productGrid.CanvasPosition = Vector2.new(
			0,
			math.clamp(productGrid.CanvasPosition.Y - scrollAmount, 0, maxScroll)
		)
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement
		and humanoid.SeatPart == seat and powered and desktopReady then
		cursorX = math.clamp(cursorX + input.Delta.X*2, 5, WIDTH-5)
		cursorY = math.clamp(cursorY + input.Delta.Y*2, 5, HEIGHT-5)
		setCursor()
	end
end)

-- Release browser text focus when leaving the computer.
-- Space also lets the seated player exit if a text field still has focus.
humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
	if humanoid.SeatPart ~= seat then
		webSearchBox:ReleaseFocus()
		shopSearchBox:ReleaseFocus()
		cursor.Visible = false
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space and humanoid.SeatPart == seat
		and UserInputService:GetFocusedTextBox() ~= nil then
		webSearchBox:ReleaseFocus()
		shopSearchBox:ReleaseFocus()
		humanoid.Jump = true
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
		webSearchBox:ReleaseFocus()
		shopSearchBox:ReleaseFocus()
		setVisible()
	end
end)

if powered then bootPC() else setVisible() end

RunService.RenderStepped:Connect(function()
	if not powered or not desktopReady then return end
	cursor.Visible = humanoid.SeatPart == seat
end)
