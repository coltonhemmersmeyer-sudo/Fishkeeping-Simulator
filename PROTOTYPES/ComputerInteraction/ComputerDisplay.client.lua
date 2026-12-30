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
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local setup = workspace:WaitForChild("Computer Model Prototype")
local computer = setup:WaitForChild("Computer")
local screenPart = computer:WaitForChild("MonitorScreenSurface")
local chair = setup:WaitForChild("Chair")
local seat = chair:WaitForChild("Seat")
local humanoid = (player.Character or player.CharacterAdded:Wait()):WaitForChild("Humanoid")
local economyRemote = ReplicatedStorage:FindFirstChild("EconomyRemote")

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

-- Bank Account desktop shortcut.
local bankShortcut = make("TextButton", {
	Name = "BankAccountShortcut", Position = UDim2.fromScale(0.045,0.34),
	Size = UDim2.fromScale(0.105,0.19), BackgroundColor3 = Color3.fromRGB(34,57,82),
	BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "",
	AutoButtonColor = false,
}, desktop)
corner(bankShortcut, 10)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.12,0.07),
	Size = UDim2.fromScale(0.76,0.56), Font = Enum.Font.GothamBold,
	Text = "$", TextColor3 = Color3.fromRGB(112,211,156), TextScaled = true,
}, bankShortcut)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.01,0.68),
	Size = UDim2.fromScale(0.98,0.22), Font = Enum.Font.Gotham,
	Text = "Bank Account", TextColor3 = C.white, TextScaled = true,
}, bankShortcut)

-- Wallet and ownership are server-authoritative. The server also queues deliveries.
local moneyCents = 10000
local purchased = {tank = false, bowl = false, camera = false}
local lastPurchaseAt = 0
local purchaseBusy = false
local lastBankActivity = "No transactions yet."
local purchaseBlockedByDoorstepPackage = false

local function applyEconomyState(state)
	if type(state) ~= "table" then return end
	if type(state.moneyCents) == "number" then
		moneyCents = state.moneyCents
	end
	if type(state.purchased) == "table" then
		purchased.tank = state.purchased.tank == true
		purchased.bowl = state.purchased.bowl == true
		purchased.camera = state.purchased.camera == true
		purchased.betta = state.purchased.betta == true
	end
	purchaseBlockedByDoorstepPackage = state.packageAtDoor == true
	if type(state.lastActivity) == "string" then
		lastBankActivity = state.lastActivity
	end
end

local function requestEconomyState()
	-- The display must still start if the optional shop server script is absent
	-- or has not created its RemoteFunction yet.
	economyRemote = economyRemote or ReplicatedStorage:FindFirstChild("EconomyRemote")
	if not economyRemote or not economyRemote:IsA("RemoteFunction") then
		return
	end

	local ok, state = pcall(function()
		return economyRemote:InvokeServer("GetState")
	end)
	if ok then applyEconomyState(state) end
end

requestEconomyState()

local bankWindow = make("Frame", {
	Name = "BankAccountWindow", Position = UDim2.fromScale(0.20,0.13),
	Size = UDim2.fromScale(0.60,0.70), BackgroundColor3 = Color3.fromRGB(242,246,250),
	BorderSizePixel = 0, Visible = false,
}, desktop)
corner(bankWindow, 10)
local bankHeader = make("Frame", {
	Size = UDim2.fromScale(1,0.16), BackgroundColor3 = Color3.fromRGB(24,48,75),
	BorderSizePixel = 0,
}, bankWindow)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.04,0.12),
	Size = UDim2.fromScale(0.70,0.72), Font = Enum.Font.GothamBold,
	Text = "Bank Account", TextColor3 = Color3.new(1,1,1),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, bankHeader)
local bankClose = make("TextButton", {
	Position = UDim2.fromScale(0.91,0.14), Size = UDim2.fromScale(0.065,0.70),
	BackgroundColor3 = Color3.fromRGB(194,69,69), BorderSizePixel = 0,
	Text = "×", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold,
	TextScaled = true, AutoButtonColor = false,
}, bankHeader)
corner(bankClose, 5)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.08,0.27),
	Size = UDim2.fromScale(0.84,0.12), Font = Enum.Font.Gotham,
	Text = "AVAILABLE BALANCE", TextColor3 = Color3.fromRGB(87,103,122),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, bankWindow)
local bankBalance = make("TextLabel", {
	Name = "BankBalance", BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.08,0.40), Size = UDim2.fromScale(0.84,0.20),
	Font = Enum.Font.GothamBold, Text = "$100.00",
	TextColor3 = Color3.fromRGB(28,139,83),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, bankWindow)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.08,0.67),
	Size = UDim2.fromScale(0.84,0.09), Font = Enum.Font.GothamBold,
	Text = "RECENT ACTIVITY", TextColor3 = Color3.fromRGB(87,103,122),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, bankWindow)
local bankActivity = make("TextLabel", {
	Name = "BankActivity", BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.08,0.77), Size = UDim2.fromScale(0.84,0.13),
	Font = Enum.Font.Gotham, Text = lastBankActivity,
	TextColor3 = Color3.fromRGB(35,47,62),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, TextWrapped = true,
}, bankWindow)

local function formatMoney(cents)
	return string.format("$%d.%02d", math.floor(cents/100), cents%100)
end

local function refreshBank()
	bankBalance.Text = formatMoney(moneyCents)
	bankActivity.Text = lastBankActivity
end
refreshBank()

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

local function toggleBrowserMaximize()
	maximized = not maximized
	if maximized then
		-- Keep nearly the same aspect ratio as the normal window so
		-- proportional page layouts do not stretch when maximized.
		browserWindow.Position = UDim2.fromScale(0.05,0.015)
		browserWindow.Size = UDim2.fromScale(0.90,0.935)
		maximize.Text = "❐"
	else
		browserWindow.Position = normalBrowserPosition
		browserWindow.Size = normalBrowserSize
		maximize.Text = "□"
	end
end
maximize.Activated:Connect(toggleBrowserMaximize)

local address = make("Frame", {
	Position = UDim2.fromScale(0.025,0.16), Size = UDim2.fromScale(0.95,0.105),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
}, browserWindow)
corner(address, 7)
local browserBackButton = make("TextButton", {
	Name = "BrowserBackButton", Position = UDim2.fromScale(0.008,0.12),
	Size = UDim2.fromScale(0.045,0.76), BackgroundColor3 = Color3.fromRGB(235,238,242),
	BorderSizePixel = 0, Text = "←", TextColor3 = Color3.fromRGB(45,55,68),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false,
}, address)
corner(browserBackButton, 5)
local addressText = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.065,0.12),
	Size = UDim2.fromScale(0.90,0.76), Font = Enum.Font.Gotham,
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
	Position = UDim2.fromScale(0.055,0.20), Size = UDim2.fromScale(0.88,0.23),
	BackgroundColor3 = Color3.fromRGB(248,250,252), BorderSizePixel = 0,
	Text = "", AutoButtonColor = false,
}, searchResults)
local videoResult = make("TextButton", {
	Position = UDim2.fromScale(0.055,0.47), Size = UDim2.fromScale(0.88,0.23),
	BackgroundColor3 = Color3.fromRGB(248,250,252), BorderSizePixel = 0,
	Text = "", AutoButtonColor = false, Visible = false,
}, searchResults)
corner(videoResult, 7)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.08),
	Size = UDim2.fromScale(0.94,0.34), Font = Enum.Font.Gotham,
	Text = "fishtube.local", TextColor3 = Color3.fromRGB(52,168,83),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, videoResult)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.025,0.43),
	Size = UDim2.fromScale(0.94,0.43), Font = Enum.Font.GothamBold,
	Text = "FishTube — Fish videos, tanks, and creators", TextColor3 = Color3.fromRGB(45,102,165),
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
}, videoResult)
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
local shopResultDescription = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.055,0.76),
	Size = UDim2.fromScale(0.88,0.10), Font = Enum.Font.Gotham,
	Text = "Browse useful products for your home, desk, and everyday life.",
	TextColor3 = Color3.fromRGB(0,0,0), TextXAlignment = Enum.TextXAlignment.Left,
	TextScaled = true, Visible = false,
}, searchResults)

local shopWebsite = make("Frame", {
	Name = "ShopWebsite", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(248,250,252), BorderSizePixel = 0, Visible = false,
}, pageArea)

-- FishTube: a fictional fish-video website. This is a local prototype UI;
-- video thumbnails and playback are placeholders until the camera system is connected.
local fishTube = make("Frame", {
	Name = "FishTubeWebsite", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(248,248,248), BorderSizePixel = 0, Visible = false,
}, pageArea)
local fishTubeHeader = make("Frame", {
	Size = UDim2.fromScale(1,0.15), BackgroundColor3 = Color3.fromRGB(255,255,255),
	BorderSizePixel = 0,
}, fishTube)
make("Frame", {
	Position = UDim2.fromScale(0,0.98), Size = UDim2.fromScale(1,0.02),
	BackgroundColor3 = Color3.fromRGB(225,225,225), BorderSizePixel = 0,
}, fishTubeHeader)
local fishTubeMark = make("Frame", {
	Position = UDim2.fromScale(0.025,0.22), Size = UDim2.fromScale(0.065,0.55),
	BackgroundColor3 = Color3.fromRGB(224,35,35), BorderSizePixel = 0,
}, fishTubeHeader)
corner(fishTubeMark, 8)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.02,0.20),
	Size = UDim2.fromScale(0.075,0.55), Font = Enum.Font.GothamBold,
	Text = "▶", TextColor3 = Color3.new(1,1,1), TextScaled = true,
}, fishTubeMark)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.10,0.20),
	Size = UDim2.fromScale(0.22,0.58), Font = Enum.Font.GothamBold,
	Text = "FishTube", TextColor3 = Color3.fromRGB(30,30,30),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
}, fishTubeHeader)
local fishTubeSearch = make("TextBox", {
	Name = "FishTubeSearch", AnchorPoint = Vector2.new(0.5,0.5),
	Position = UDim2.fromScale(0.54,0.50), Size = UDim2.fromScale(0.30,0.55),
	BackgroundColor3 = Color3.fromRGB(247,247,247), BorderSizePixel = 0,
	Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Search fish videos",
	PlaceholderColor3 = Color3.fromRGB(110,110,110), TextColor3 = Color3.fromRGB(25,25,25),
	TextScaled = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
}, fishTubeHeader)
corner(fishTubeSearch, 18)
make("UIPadding", {PaddingLeft = UDim.new(0,12), PaddingRight = UDim.new(0,8)}, fishTubeSearch)
local yourChannelButton = make("TextButton", {
	Name = "YourChannelButton", AnchorPoint = Vector2.new(1,0.5),
	Position = UDim2.fromScale(0.975,0.50), Size = UDim2.fromScale(0.19,0.55),
	BackgroundColor3 = Color3.fromRGB(235,238,242), BorderSizePixel = 0,
	Text = "Your Channel", TextColor3 = Color3.fromRGB(35,45,58),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false,
}, fishTubeHeader)
corner(yourChannelButton, 8)
local fishTubeHome = make("ScrollingFrame", {
	Name = "FishTubeHome", Position = UDim2.fromScale(0.025,0.16),
	Size = UDim2.fromScale(0.95,0.83), BackgroundTransparency = 1,
	BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0,560),
	ScrollBarThickness = 10, ScrollBarImageColor3 = Color3.fromRGB(145,145,145),
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, fishTube)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(12,8),
	Size = UDim2.new(1,-24,0,42), Font = Enum.Font.GothamBold,
	Text = "Recommended fish videos", TextColor3 = Color3.fromRGB(30,30,30),
	TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left,
}, fishTubeHome)
local fishVideoData = {
	{title = "Setting Up a Healthy Goldfish Aquarium", creator = "Aquarium Guide", views = "128K views", age = "2 days ago", duration = "12:48", color = Color3.fromRGB(72,145,170), symbol = "🐟"},
	{title = "My Ranchu Goldfish Are Growing!", creator = "The Goldfish Room", views = "42K views", age = "1 week ago", duration = "8:21", color = Color3.fromRGB(202,139,73), symbol = "🐠"},
	{title = "Aquarium Cleaning Day — Full Tank Reset", creator = "Fin Friends", views = "16K views", age = "3 days ago", duration = "15:06", color = Color3.fromRGB(65,125,100), symbol = "♻"},
	{title = "Choosing the Right Filter for Goldfish", creator = "Tank Talk", views = "9.4K views", age = "5 days ago", duration = "10:32", color = Color3.fromRGB(80,105,160), symbol = "💧"},
}
local fishVideoButtons = {}
for index, video in ipairs(fishVideoData) do
	local column = (index-1)%2
	local row = math.floor((index-1)/2)
	local card = make("TextButton", {
		Name = "FishVideoCard"..index,
		Position = UDim2.fromOffset(10 + column*475,58 + row*245),
		Size = UDim2.fromOffset(455,225),
		BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
		Text = "", AutoButtonColor = false,
	}, fishTubeHome)
	corner(card, 9)
	local thumb = make("Frame", {
		Position = UDim2.fromOffset(10,10), Size = UDim2.fromOffset(190,190),
		BackgroundColor3 = video.color, BorderSizePixel = 0,
	}, card)
	corner(thumb, 8)
	make("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1,1),
		Font = Enum.Font.GothamBold, Text = video.symbol,
		TextColor3 = Color3.new(1,1,1), TextScaled = true,
	}, thumb)
	make("TextLabel", {
		BackgroundColor3 = Color3.fromRGB(25,25,25), BackgroundTransparency = 0.12,
		AnchorPoint = Vector2.new(1,1), Position = UDim2.new(0.97,0,0.96,0),
		Size = UDim2.fromOffset(62,25), Font = Enum.Font.GothamBold,
		Text = video.duration, TextColor3 = Color3.new(1,1,1), TextScaled = true,
	}, thumb)
	make("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(212,16),
		Size = UDim2.new(1,-224,0,100), Font = Enum.Font.GothamBold,
		Text = video.title, TextColor3 = Color3.fromRGB(30,30,30),
		TextSize = 22, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, card)
	make("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(212,122),
		Size = UDim2.new(1,-224,0,72), Font = Enum.Font.Gotham,
		Text = video.creator.."\n"..video.views.." • "..video.age,
		TextColor3 = Color3.fromRGB(105,105,105), TextSize = 17,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, card)
	table.insert(fishVideoButtons, card)
end
fishTubeHome.CanvasSize = UDim2.fromOffset(0,58 + math.ceil(#fishVideoData/2)*245 + 12)

local fishTubeChannel = make("Frame", {
	Name = "FishTubeChannel", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(248,248,248), BorderSizePixel = 0, Visible = false,
}, fishTube)
local channelCreated = false
local createdChannelName = ""
local channelHeading = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.08,0.12),
	Size = UDim2.fromScale(0.84,0.13), Font = Enum.Font.GothamBold,
	Text = "Your Channel", TextColor3 = Color3.fromRGB(30,30,30),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
}, fishTubeChannel)
local channelDescription = make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.08,0.28),
	Size = UDim2.fromScale(0.84,0.13), Font = Enum.Font.Gotham,
	Text = "Create a channel to start sharing your fishkeeping videos.",
	TextColor3 = Color3.fromRGB(85,85,85), TextScaled = true, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
}, fishTubeChannel)
local channelNameBox = make("TextBox", {
	Name = "ChannelNameBox", Position = UDim2.fromScale(0.08,0.46),
	Size = UDim2.fromScale(0.58,0.12), BackgroundColor3 = Color3.new(1,1,1),
	BorderSizePixel = 0, Font = Enum.Font.Gotham, Text = "",
	PlaceholderText = "Channel name", PlaceholderColor3 = Color3.fromRGB(125,125,125),
	TextColor3 = Color3.fromRGB(25,25,25), TextScaled = true,
	ClearTextOnFocus = false,
}, fishTubeChannel)
corner(channelNameBox, 7)
make("UIStroke", {Color = Color3.fromRGB(215,220,226), Thickness = 1}, channelNameBox)
local createChannelButton = make("TextButton", {
	Name = "CreateChannelButton", Position = UDim2.fromScale(0.69,0.46),
	Size = UDim2.fromScale(0.23,0.12), BackgroundColor3 = Color3.fromRGB(45,115,190),
	BorderSizePixel = 0, Text = "Create Channel", TextColor3 = Color3.new(1,1,1),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false,
}, fishTubeChannel)
corner(createChannelButton, 7)
local uploadVideoButton = make("TextButton", {
	Name = "UploadVideoButton", Position = UDim2.fromScale(0.08,0.63),
	Size = UDim2.fromScale(0.35,0.12), BackgroundColor3 = Color3.fromRGB(185,190,197),
	BorderSizePixel = 0, Text = "Upload Video", TextColor3 = Color3.fromRGB(90,95,102),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false,
	Visible = false, Active = false,
}, fishTubeChannel)
corner(uploadVideoButton, 7)
local channelBackButton = make("TextButton", {
	Name = "ChannelBackButton", Position = UDim2.fromScale(0.08,0.82),
	Size = UDim2.fromScale(0.18,0.09), BackgroundColor3 = Color3.fromRGB(230,233,237),
	BorderSizePixel = 0, Text = "← Back to videos", TextColor3 = Color3.fromRGB(35,45,58),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false,
}, fishTubeChannel)
corner(channelBackButton, 7)
local function refreshChannelPage()
	if channelCreated then
		channelHeading.Text = createdChannelName
		channelDescription.Text = "Your channel is ready. You can upload a video once you have recorded footage."
		channelNameBox.Visible = false
		createChannelButton.Visible = false
		uploadVideoButton.Visible = true
	else
		channelHeading.Text = "Your Channel"
		channelDescription.Text = "Create a channel to start sharing your fishkeeping videos."
		channelNameBox.Visible = true
		createChannelButton.Visible = true
		uploadVideoButton.Visible = false
	end
end
local function showChannelPage()
	fishTubeHome.Visible = false
	fishTubePlayer.Visible = false
	fishTubeChannel.Visible = true
	refreshChannelPage()
end
yourChannelButton.Activated:Connect(showChannelPage)
createChannelButton.Activated:Connect(function()
	local name = string.gsub(channelNameBox.Text, "^%s*(.-)%s*$", "%1")
	if name == "" then
		channelDescription.Text = "Please enter a channel name first."
		return
	end
	createdChannelName = string.sub(name,1,32)
	channelCreated = true
	refreshChannelPage()
end)
uploadVideoButton.Activated:Connect(function()
	channelDescription.Text = "No footage available yet. You will need to record a video with the in-game camera first."
end)
channelBackButton.Activated:Connect(function()
	fishTubeChannel.Visible = false
	fishTubeHome.Visible = true
end)
local fishTubePlayer = make("Frame", {
	Name = "FishTubePlayer", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(248,248,248), BorderSizePixel = 0, Visible = false,
}, fishTube)
local fishTubeBack = make("TextButton", {
	Position = UDim2.fromScale(0.02,0.02), Size = UDim2.fromScale(0.12,0.075),
	BackgroundColor3 = Color3.fromRGB(232,232,232), BorderSizePixel = 0,
	Text = "← Back", TextColor3 = Color3.fromRGB(30,30,30),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false, ZIndex = 10,
}, fishTubePlayer)
corner(fishTubeBack, 6)
local fishTubeVideoScreen = make("Frame", {
	Position = UDim2.fromScale(0.08,0.17), Size = UDim2.fromScale(0.84,0.74),
	BackgroundColor3 = Color3.fromRGB(12,16,21), BorderSizePixel = 0, ZIndex = 1,
}, fishTubePlayer)
local playIcon = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.46),
	Size = UDim2.fromScale(0.14,0.22), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, Text = "▶", TextColor3 = Color3.fromRGB(235,235,235),
	TextScaled = true, ZIndex = 2,
}, fishTubeVideoScreen)
local fishTubeVideoTitle = make("TextLabel", {
	BackgroundColor3 = Color3.fromRGB(12,16,21), BackgroundTransparency = 0.12,
	Position = UDim2.fromScale(0.02,0.78), Size = UDim2.fromScale(0.96,0.10),
	Font = Enum.Font.GothamBold, Text = "Video title",
	TextColor3 = Color3.new(1,1,1), TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10,
}, fishTubePlayer)
local fishTubeVideoMeta = make("TextLabel", {
	BackgroundColor3 = Color3.fromRGB(12,16,21), BackgroundTransparency = 0.12,
	Position = UDim2.fromScale(0.02,0.89), Size = UDim2.fromScale(0.96,0.08),
	Font = Enum.Font.Gotham, Text = "Creator • 0 views",
	TextColor3 = Color3.fromRGB(220,225,232), TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10,
}, fishTubePlayer)

local function openFishTubeVideo(index)
	local video = fishVideoData[index]
	if not video then return end
	fishTubeHome.Visible = false
	fishTubeChannel.Visible = false
	fishTubePlayer.Visible = true
	fishTubeHeader.Visible = true
	fishTubeVideoTitle.Text = video.title
	fishTubeVideoMeta.Text = video.creator.." • "..video.views.." • "..video.age
end
for index, card in ipairs(fishVideoButtons) do
	card.Activated:Connect(function() openFishTubeVideo(index) end)
end
fishTubeBack.Activated:Connect(function()
	fishTubePlayer.Visible = false
	fishTubeHome.Visible = true
end)
fishTubeSearch.FocusLost:Connect(function(enterPressed)
	if enterPressed then fishTubeSearch:ReleaseFocus() end
end)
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
local fishStoreButton = make("TextButton", {
	Name = "FishStoreButton", Position = UDim2.fromScale(0.77,0.20),
	Size = UDim2.fromScale(0.18,0.48), BackgroundColor3 = Color3.fromRGB(239,247,255),
	BorderSizePixel = 0, Text = "Fish Store", TextColor3 = Color3.fromRGB(35,75,120),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false,
}, shopBanner)
corner(fishStoreButton, 8)
local fishStoreWebsite = make("Frame", {
	Name = "FishStoreWebsite", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(247,250,252), BorderSizePixel = 0, Visible = false,
}, pageArea)
local fishStoreHeader = make("Frame", {
	Size = UDim2.fromScale(1,0.27), BackgroundColor3 = Color3.fromRGB(25,105,135),
	BorderSizePixel = 0,
}, fishStoreWebsite)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.05,0.12),
	Size = UDim2.fromScale(0.75,0.34), Font = Enum.Font.GothamBold,
	Text = "Fish Store", TextColor3 = Color3.new(1,1,1), TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left,
}, fishStoreHeader)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.05,0.52),
	Size = UDim2.fromScale(0.88,0.25), Font = Enum.Font.Gotham,
	Text = "Browse fish for your aquariums.", TextColor3 = Color3.fromRGB(235,246,250),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
}, fishStoreHeader)
local bettaCard = make("TextButton", {
	Name = "OpenProduct_betta", Position = UDim2.fromScale(0.035,0.34),
	Size = UDim2.fromScale(0.93,0.28), BackgroundColor3 = Color3.new(1,1,1),
	BorderSizePixel = 0, Text = "", AutoButtonColor = false,
}, fishStoreWebsite)
corner(bettaCard, 9)
make("UIStroke", {Color = Color3.fromRGB(220,228,233), Thickness = 1}, bettaCard)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.03,0.08),
	Size = UDim2.fromScale(0.22,0.84), Font = Enum.Font.GothamBold,
	Text = "🐟", TextColor3 = Color3.fromRGB(25,105,135), TextScaled = true,
}, bettaCard)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.28,0.12),
	Size = UDim2.fromScale(0.67,0.26), Font = Enum.Font.GothamBold,
	Text = "Betta Fish", TextColor3 = Color3.fromRGB(20,25,30),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
}, bettaCard)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.28,0.42),
	Size = UDim2.fromScale(0.67,0.22), Font = Enum.Font.Gotham,
	Text = "Colorful betta • Delivered in a water bag", TextColor3 = Color3.fromRGB(50,60,70),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
}, bettaCard)
make("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromScale(0.28,0.68),
	Size = UDim2.fromScale(0.67,0.20), Font = Enum.Font.GothamBold,
	Text = "$14.99", TextColor3 = Color3.fromRGB(35,120,85),
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
}, bettaCard)

local shopSearchBox = make("TextBox", {
	Name = "ShopSearchBox", AnchorPoint = Vector2.new(0.5,0),
	Position = UDim2.fromScale(0.5,0.40), Size = UDim2.fromScale(0.62,0.12),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
	Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Search products",
	PlaceholderColor3 = Color3.fromRGB(0,0,0), TextColor3 = Color3.fromRGB(0,0,0),
	TextSize = 20, TextScaled = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
}, shopWebsite)
corner(shopSearchBox, 12)
make("UIPadding", {PaddingLeft = UDim.new(0,18), PaddingRight = UDim.new(0,12)}, shopSearchBox)

-- Product detail page, including intentionally suspicious fictional ads/reviews.
local productDetail = make("ScrollingFrame", {
	Name = "ProductDetail", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0, Visible = false,
	CanvasSize = UDim2.new(0,0,0,1420), CanvasPosition = Vector2.new(0,0),
	ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 18,
	ScrollBarImageColor3 = Color3.fromRGB(105,125,150), AutomaticCanvasSize = Enum.AutomaticSize.None,
}, pageArea)

local detailBack = make("TextButton", {
	Position = UDim2.new(0.035,0,0,16), Size = UDim2.new(0.16,0,0,44),
	BackgroundColor3 = Color3.fromRGB(232,237,243), BorderSizePixel = 0,
	Text = "← Back", TextColor3 = Color3.fromRGB(0,0,0),
	Font = Enum.Font.GothamBold, TextSize = 26, AutoButtonColor = false,
}, productDetail)
corner(detailBack, 7)

local detailTitle = make("TextLabel", {
	Position = UDim2.new(0.035,0,0,68), Size = UDim2.new(0.92,0,0,52),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "5 Gallon Fish Tank", TextColor3 = Color3.fromRGB(0,0,0),
	TextXAlignment = Enum.TextXAlignment.Left, TextSize = 36,
}, productDetail)

local detailImagePanel = make("Frame", {
	Position = UDim2.new(0.035,0,0,132), Size = UDim2.new(0.63,0,0,270),
	BackgroundColor3 = Color3.fromRGB(242,246,248), BorderSizePixel = 0,
}, productDetail)
corner(detailImagePanel, 10)
local detailImage = make("ImageLabel", {
	Size = UDim2.fromScale(1,1), BackgroundTransparency = 1,
	Image = "rbxassetid://137147437894899",
	ScaleType = Enum.ScaleType.Fit, Visible = false,
}, detailImagePanel)
local detailEmoji = make("TextLabel", {
	Size = UDim2.fromScale(1,1), BackgroundTransparency = 1,
	Font = Enum.Font.Gotham, Text = "🐠", TextSize = 150, Visible = false,
}, detailImagePanel)

-- Tall, narrow sidebar advertisement. It remains entirely inside the page width.
local adPanel = make("Frame", {
	Position = UDim2.new(0.70,0,0,132), Size = UDim2.new(0.265,0,0,390),
	BackgroundColor3 = Color3.fromRGB(255,244,204), BorderSizePixel = 0,
}, productDetail)
corner(adPanel, 9)
make("UIStroke", {Color = Color3.fromRGB(224,184,89), Thickness = 2}, adPanel)
local adClose = make("TextButton", {
	Position = UDim2.new(1,-34,0,5), Size = UDim2.fromOffset(27,27),
	BackgroundColor3 = Color3.fromRGB(225,225,225), BorderSizePixel = 0,
	Text = "×", TextColor3 = Color3.fromRGB(0,0,0),
	Font = Enum.Font.GothamBold, TextSize = 22, AutoButtonColor = false,
}, adPanel)
corner(adClose, 5)
local adButton = make("TextButton", {
	Position = UDim2.fromOffset(7,35), Size = UDim2.new(1,-14,1,-42),
	BackgroundTransparency = 1, BorderSizePixel = 0,
	Text = "", AutoButtonColor = false,
}, adPanel)
local adHeading = make("TextLabel", {
	Position = UDim2.fromOffset(10,55), Size = UDim2.new(1,-20,0,55),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "SPECIAL OFFER", TextColor3 = Color3.fromRGB(110,55,20),
	TextSize = 23, TextWrapped = true,
}, adPanel)
local adMessage = make("TextLabel", {
	Position = UDim2.fromOffset(10,105), Size = UDim2.new(1,-20,0,75),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "GET A FISH BOWL NOW!", TextColor3 = Color3.fromRGB(110,55,20),
	TextSize = 25, TextWrapped = true,
}, adPanel)
local adLinkText = make("TextLabel", {
	Position = UDim2.fromOffset(10,330), Size = UDim2.new(1,-20,0,45),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "SEE THE DEAL  →", TextColor3 = Color3.fromRGB(110,55,20),
	TextSize = 21, TextWrapped = true,
}, adPanel)
local adFishBowlImage = make("ImageLabel", {
	Name = "FishBowlAdImage",
	Position = UDim2.fromOffset(38,185), Size = UDim2.new(1,-76,0,125),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BackgroundTransparency = 0,
	Image = "rbxassetid://117074832145193", ScaleType = Enum.ScaleType.Fit,
	BorderSizePixel = 0,
}, adPanel)
corner(adFishBowlImage, 7)

local detailPrice = make("TextLabel", {
	Position = UDim2.new(0.035,0,0,535), Size = UDim2.new(0.92,0,0,48),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "$39.99", TextColor3 = Color3.fromRGB(25,115,67),
	TextXAlignment = Enum.TextXAlignment.Left, TextSize = 38,
}, productDetail)
local detailRating = make("TextLabel", {
	Position = UDim2.new(0.035,0,0,585), Size = UDim2.new(0.92,0,0,45),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "★ 4.1 out of 5 (6 reviews)", TextColor3 = Color3.fromRGB(0,0,0),
	TextXAlignment = Enum.TextXAlignment.Left, TextSize = 29,
}, productDetail)
local detailDescription = make("TextLabel", {
	Position = UDim2.new(0.035,0,0,640), Size = UDim2.new(0.92,0,0,180),
	BackgroundColor3 = Color3.fromRGB(246,248,250), BorderSizePixel = 0,
	Font = Enum.Font.Gotham, Text = "A compact starter aquarium.",
	TextColor3 = Color3.fromRGB(0,0,0), TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 27,
}, productDetail)
corner(detailDescription, 7)
make("UIPadding", {PaddingLeft = UDim.new(0,14), PaddingRight = UDim.new(0,14), PaddingTop = UDim.new(0,12), PaddingBottom = UDim.new(0,10)}, detailDescription)

local purchaseButton = make("TextButton", {
	Name = "PurchaseButton", Position = UDim2.new(0.035,0,0,835),
	Size = UDim2.new(0.92,0,0,56), BackgroundColor3 = Color3.fromRGB(39,145,86),
	BorderSizePixel = 0, Text = "Purchase",
	TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold,
	TextSize = 27, AutoButtonColor = false,
}, productDetail)
corner(purchaseButton, 8)
local purchaseMessage = make("TextLabel", {
	Name = "PurchaseMessage", Position = UDim2.new(0.035,0,0,895),
	Size = UDim2.new(0.92,0,0,38), BackgroundTransparency = 1,
	Font = Enum.Font.Gotham, Text = "", TextColor3 = Color3.fromRGB(35,110,65),
	TextXAlignment = Enum.TextXAlignment.Left, TextSize = 22, TextWrapped = true,
}, productDetail)

local reviewsTitle = make("TextLabel", {
	Position = UDim2.new(0.035,0,0,945), Size = UDim2.new(0.92,0,0,48),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "Customer reviews", TextColor3 = Color3.fromRGB(0,0,0),
	TextXAlignment = Enum.TextXAlignment.Left, TextSize = 32,
}, productDetail)
local reviewsText = make("TextLabel", {
	Position = UDim2.new(0.035,0,0,1000), Size = UDim2.new(0.92,0,0,280),
	BackgroundColor3 = Color3.fromRGB(246,248,250), BorderSizePixel = 0,
	Font = Enum.Font.Gotham, Text = "", TextColor3 = Color3.fromRGB(0,0,0),
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top, TextSize = 26,
}, productDetail)
corner(reviewsText, 7)
make("UIPadding", {PaddingLeft = UDim.new(0,14), PaddingRight = UDim.new(0,14), PaddingTop = UDim.new(0,12), PaddingBottom = UDim.new(0,10)}, reviewsText)

local fakeVirusPopup = make("Frame", {
	Name = "FakeVirusPopup", AnchorPoint = Vector2.new(0.5,0.5),
	Position = UDim2.fromScale(0.5,0.5), Size = UDim2.fromScale(0.52,0.34),
	BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0,
	Visible = false, ZIndex = 30,
}, productDetail)
corner(fakeVirusPopup, 9)
make("UIStroke", {Color = Color3.fromRGB(195,45,45), Thickness = 3}, fakeVirusPopup)
local fakeVirusText = make("TextLabel", {
	Position = UDim2.fromScale(0.06,0.10), Size = UDim2.fromScale(0.88,0.68),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "SECURITY WARNING\nThis suspicious link was blocked. No file was downloaded.",
	TextColor3 = Color3.fromRGB(35,35,35), TextWrapped = true,
	TextScaled = true, ZIndex = 31,
}, fakeVirusPopup)
local fakeVirusClose = make("TextButton", {
	Position = UDim2.fromScale(0.25,0.79), Size = UDim2.fromScale(0.50,0.14),
	BackgroundColor3 = Color3.fromRGB(55,105,165), BorderSizePixel = 0,
	Text = "Close", TextColor3 = Color3.new(1,1,1),
	Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false,
	ZIndex = 31,
}, fakeVirusPopup)
corner(fakeVirusClose, 5)

local botScamLink

local function refreshPurchaseButton(productKey)
	local prices = {tank = 3999, bowl = 2999, camera = 4999, betta = 1499}
	local price = prices[productKey] or 0
	if purchased[productKey] then
		purchaseButton.Text = "Already Purchased"
		purchaseButton.BackgroundColor3 = Color3.fromRGB(105,119,132)
		purchaseButton.Active = false
		purchaseMessage.Text = "You already own this item."
		purchaseMessage.TextColor3 = Color3.fromRGB(35,110,65)
	elseif purchaseBlockedByDoorstepPackage then
		purchaseButton.Text = "Pick Up Package First"
		purchaseButton.BackgroundColor3 = Color3.fromRGB(105,119,132)
		purchaseButton.Active = false
		purchaseMessage.Text = "Take the package from your front door before placing another order."
		purchaseMessage.TextColor3 = Color3.fromRGB(180,95,45)
	else
		purchaseButton.Text = "Purchase  •  " .. formatMoney(price)
		purchaseButton.BackgroundColor3 = Color3.fromRGB(39,145,86)
		purchaseButton.Active = true
		purchaseMessage.Text = ""
	end
end

local currentProductKey = nil
local function attemptPurchase()
	if purchaseBusy or not currentProductKey then return end
	if currentProductKey ~= "tank" and currentProductKey ~= "bowl" and currentProductKey ~= "camera" and currentProductKey ~= "betta" then return end
	if purchaseBlockedByDoorstepPackage then
		refreshPurchaseButton(currentProductKey)
		return
	end
	local now = os.clock()
	if now - lastPurchaseAt < 0.8 then return end
	lastPurchaseAt = now
	purchaseBusy = true
	purchaseButton.Active = false
	purchaseButton.Text = "Processing..."

	economyRemote = economyRemote or ReplicatedStorage:FindFirstChild("EconomyRemote")
	if not economyRemote or not economyRemote:IsA("RemoteFunction") then
		purchaseBusy = false
		purchaseButton.Active = true
		purchaseButton.Text = "Shop unavailable"
		purchaseMessage.Text = "The shop server is not running."
		return
	end

	local ok, result = pcall(function()
		return economyRemote:InvokeServer("Purchase", currentProductKey)
	end)

	if ok and type(result) == "table" then
		applyEconomyState(result)
		refreshBank()
		refreshPurchaseButton(currentProductKey)
		if result.success then
			purchaseMessage.Text = "Purchase successful! Your package is on its way."
			purchaseMessage.TextColor3 = Color3.fromRGB(35,125,70)
		else
			purchaseMessage.Text = result.message or "Purchase could not be completed."
			purchaseMessage.TextColor3 = Color3.fromRGB(180,65,55)
		end
	else
		purchaseMessage.Text = "Could not contact the shop. Please try again."
		purchaseMessage.TextColor3 = Color3.fromRGB(180,65,55)
		purchaseButton.Active = true
		refreshPurchaseButton(currentProductKey)
	end

	task.delay(0.35, function()
		purchaseBusy = false
	end)
end

local function showProduct(isBowl)
	currentProductKey = (isBowl == "bowl" and "bowl") or (isBowl == "camera" and "camera") or (isBowl == "luxury" and "luxury") or (isBowl == "betta" and "betta") or "tank"
	purchaseButton.Visible = currentProductKey == "tank" or currentProductKey == "bowl" or currentProductKey == "camera" or currentProductKey == "betta"
	purchaseMessage.Visible = purchaseButton.Visible
	purchaseMessage.Text = ""
	requestEconomyState()
	refreshPurchaseButton(currentProductKey == "luxury" and "tank" or currentProductKey)
	productDetail.CanvasPosition = Vector2.new(0,0)
	productDetail.Visible = true
	shopWebsite.Visible = false
	searchResults.Visible = false
	searchHome.Visible = false
	fakeVirusPopup.Visible = false
	adPanel.Visible = isBowl ~= "bowl" and isBowl ~= "betta"
	botScamLink.Visible = isBowl == "bowl"
	if isBowl == "camera" then
		detailTitle.Text = "Digital Fish Camera"
		detailImage.Visible = false
		detailEmoji.Text = "📷"
		detailEmoji.Visible = true
		detailPrice.Text = "$49.99"
		detailRating.Text = "★ 4.5 out of 5 (8 reviews)"
		detailDescription.Text = "A simple digital camera for capturing photos and videos of your fish. Compact, easy to use, and ready for your next aquarium update."
		reviewsTitle.Text = "Customer reviews — 4.5 / 5"
		reviewsText.Text = "★★★★★  Great little camera! The pictures of my fish come out clear.\n★★★★★  Easy to use and perfect for recording my aquarium.\n★★★★☆  Good quality for the price.\n★★★★☆  Setup was simple, and it works just as expected."
		addressText.Text = "https://shop.local/product/digital-fish-camera"
	elseif isBowl == "bowl" then
		detailTitle.Text = "Glass Fish Bowl"
		detailImage.Image = "rbxassetid://117074832145193"
		detailImage.Visible = true
		detailEmoji.Visible = false
		detailPrice.Text = "$29.99"
		detailRating.Text = "★ 1.5 out of 5 (6 reviews)"
		detailDescription.Text = "A decorative glass bowl advertised as an easy fish home. The reviews warn that it is cramped, difficult to maintain, and unsuitable for most fish."
		reviewsTitle.Text = "Customer reviews — 1.5 / 5"
		reviewsText.Text = "★☆☆☆☆  Not a proper home for a fish.\n★☆☆☆☆  Much smaller than the ad suggested.\n★★☆☆☆  Hard to keep clean.\n★☆☆☆☆  Important care information is missing."
		addressText.Text = "https://fishbowl-deals.local"
	elseif isBowl == "betta" then
		detailTitle.Text = "Betta Fish"
		detailImage.Visible = false
		detailEmoji.Text = "🐟"
		detailEmoji.Visible = true
		detailPrice.Text = "$14.99"
		detailRating.Text = "New arrival"
		detailDescription.Text = "A colorful betta fish, delivered in a sealed water bag. After delivery, carry the bag to an aquarium and release the fish into the tank."
		reviewsTitle.Text = "About this fish"
		reviewsText.Text = "A first fishkeeping game prototype focused on delivery, release, and basic swimming movement."
		addressText.Text = "https://fishstore.local/product/betta"
	elseif isBowl == "luxury" then
		detailTitle.Text = "Luxurious Aquarium"
		detailImage.Image = "rbxassetid://115211451921981"
		detailImage.Visible = true
		detailEmoji.Visible = false
		detailPrice.Text = "Coming soon"
		detailRating.Text = "New product"
		detailDescription.Text = "A large, premium aquarium with an extended panoramic viewing area. Exact water capacity has not been confirmed yet."
		reviewsTitle.Text = "Customer reviews"
		reviewsText.Text = "No customer reviews yet."
		addressText.Text = "https://shop.local/product/luxurious-aquarium"
	else
		detailTitle.Text = "5 Gallon Fish Tank"
		detailImage.Image = "rbxassetid://137147437894899"
		detailImage.Visible = true
		detailEmoji.Visible = false
		detailPrice.Text = "$39.99"
		detailRating.Text = "★ 4.1 out of 5 (6 reviews)"
		detailDescription.Text = "A compact glass aquarium with a clear viewing panel and simple rectangular design. Five gallons is only appropriate for species with suitable small-tank needs; it is far too small for goldfish."
		reviewsTitle.Text = "Customer reviews — 4.1 / 5"
		reviewsText.Text = "★★★★★  Clear glass and a nice compact design.\n★★★★☆  Easy to set up; filter sold separately.\n★★★★☆  Good value for the right fish.\n★★★☆☆  Check the size before buying."
		addressText.Text = "https://shop.local/product/5-gallon-tank"
	end
end

botScamLink = make("TextButton", {
	Position = UDim2.new(0.035,0,0,1310), Size = UDim2.new(0.92,0,0,70),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
	Text = "WANT 999,999,999 ROBUX???  CLICK HERE!!!",
	TextColor3 = Color3.fromRGB(25,85,190), TextSize = 28, TextWrapped = true,
	Visible = false, AutoButtonColor = false,
}, productDetail)
local function showShopListing()
	productDetail.Visible = false
	shopWebsite.Visible = currentProductKey ~= "betta"
	fishStoreWebsite.Visible = currentProductKey == "betta"
	fakeVirusPopup.Visible = false
	addressText.Text = currentProductKey == "betta" and "https://fishstore.local" or "https://shop.local"
end
fishStoreButton.Activated:Connect(function()
	shopWebsite.Visible = false
	fishStoreWebsite.Visible = true
	addressText.Text = "https://fishstore.local"
end)
bettaCard.Activated:Connect(function() showProduct("betta") end)
detailBack.Activated:Connect(showShopListing)
adClose.Activated:Connect(function() adPanel.Visible = false end)
adButton.Activated:Connect(function() showProduct("bowl") end)
fakeVirusClose.Activated:Connect(function() fakeVirusPopup.Visible = false end)

local function triggerFakeVirusLink()
	fakeVirusPopup.Visible = true
	fakeVirusText.Text = "SECURITY WARNING\nSuspicious link blocked. No file was downloaded. This fake alert will disappear in 15 seconds."
	task.delay(15, function()
		if fakeVirusPopup.Parent and fakeVirusPopup.Visible then
			fakeVirusPopup.Visible = false
		end
	end)
end

botScamLink.Activated:Connect(triggerFakeVirusLink)

local productGrid = make("ScrollingFrame", {
	Name = "ProductGrid", Position = UDim2.fromScale(0.035,0.56),
	Size = UDim2.fromScale(0.93,0.40), BackgroundTransparency = 1,
	BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0,504),
	ScrollBarThickness = 12, ScrollBarImageColor3 = Color3.fromRGB(90,110,145),
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, shopWebsite)
local productData = {
	{name = "5 Gallon Fish Tank", price = "$39.99", image = "rbxassetid://137147437894899", color = Color3.fromRGB(238,242,246), accent = Color3.fromRGB(35,120,150), detail = "Compact glass aquarium", productKey = "tank"},
	{name = "Glass Fish Bowl", price = "$29.99", image = "rbxassetid://117074832145193", color = Color3.fromRGB(238,242,246), accent = Color3.fromRGB(35,120,150), detail = "Decorative glass bowl", productKey = "bowl"},
	{name = "Luxurious Aquarium", price = "Coming soon", image = "rbxassetid://115211451921981", color = Color3.fromRGB(238,242,246), accent = Color3.fromRGB(35,120,150), detail = "Large premium aquarium", productKey = "luxury"},
	{name = "Digital Fish Camera", price = "$49.99", image = "", emoji = "📷", color = Color3.fromRGB(238,242,246), accent = Color3.fromRGB(35,120,150), detail = "Capture fish photos and videos", productKey = "camera"},
}
local productCardButtons = {}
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
	if product.image ~= "" then
		make("ImageLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(1,1),
			Image = product.image,
			ScaleType = Enum.ScaleType.Fit,
		}, artPanel)
	else
		make("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(1,1),
			Font = Enum.Font.Gotham, Text = product.emoji or "📷",
			TextScaled = true,
		}, artPanel)
	end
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
	local productCardButton = make("TextButton", {
		Name = "OpenProduct_" .. product.productKey, Size = UDim2.fromScale(1,1),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, card)
	productCardButton.Activated:Connect(function() showProduct(product.productKey) end)
	table.insert(productCardButtons, productCardButton)
end
local function submitWebSearch()
	local query = string.gsub(webSearchBox.Text, "^%s*(.-)%s*$", "%1")
	if query == "" then return end
	resultsQuery.Text = 'Search results for "' .. query .. '"'
	local normalized = string.lower(query):gsub("%s+", "")
	local typo = normalized == "shof" or normalized == "shpo" or normalized == "shp"
	local wantsVideos = normalized:find("video", 1, true) ~= nil
		or normalized:find("fishtube", 1, true) ~= nil
		or normalized:find("youtube", 1, true) ~= nil
	local wantsShop = normalized:find("shop", 1, true) ~= nil
	local genericSearch = not wantsVideos and not wantsShop
	didYouMean.Visible = typo
	if typo then
		didYouMean.Text = "Did you mean: Shop?"
	else
		didYouMean.Text = ""
	end
	-- A specific search shows its matching site only. General searches show both.
	videoResult.Visible = wantsVideos or genericSearch
	shopResult.Visible = wantsShop or genericSearch
	shopResultDescription.Visible = wantsShop or genericSearch
	if wantsVideos and not genericSearch then
		videoResult.Position = UDim2.fromScale(0.055,0.20)
	elseif genericSearch then
		videoResult.Position = UDim2.fromScale(0.055,0.47)
	end
	addressText.Text = "https://search.local/?q=" .. query
	searchHome.Visible = false
	shopWebsite.Visible = false
	fishTube.Visible = false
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
	fishTube.Visible = false
	productDetail.Visible = false
	shopWebsite.Visible = true
	addressText.Text = "https://shop.local"
end
shopResult.Activated:Connect(openShopResult)

local function openFishTube()
	searchResults.Visible = false
	searchHome.Visible = false
	shopWebsite.Visible = false
	productDetail.Visible = false
	fishTube.Visible = true
	fishTubeHome.Visible = true
	fishTubePlayer.Visible = false
	fishTubeChannel.Visible = false
	fishTubeHome.CanvasPosition = Vector2.new(0,0)
	fishTubeSearch.Text = ""
	addressText.Text = "https://fishtube.local"
end
videoResult.Activated:Connect(openFishTube)

local function browserGoBack()
	if fishTube.Visible and fishTubePlayer.Visible then
		fishTubePlayer.Visible = false
		fishTubeHome.Visible = true
		return
	end
	if fishTube.Visible and fishTubeChannel.Visible then
		fishTubeChannel.Visible = false
		fishTubeHome.Visible = true
		return
	end
	if fishTube.Visible then
		fishTube.Visible = false
		searchResults.Visible = true
		addressText.Text = "https://search.local"
		return
	end
	if productDetail.Visible then
		showShopListing()
		return
	end
	if shopWebsite.Visible or fishStoreWebsite.Visible then
		shopWebsite.Visible = false
		fishStoreWebsite.Visible = false
		searchResults.Visible = true
		addressText.Text = "https://search.local"
		return
	end
	if searchResults.Visible then
		searchResults.Visible = false
		searchHome.Visible = true
		addressText.Text = "https://search.local"
	end
end
browserBackButton.Activated:Connect(browserGoBack)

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
	fishStoreWebsite.Visible = false
	productDetail.Visible = false
	fishTube.Visible = false
	fishTubeHome.Visible = true
	fishTubePlayer.Visible = false
	fishTubeSearch.Text = ""
	videoResult.Visible = false
	shopResult.Visible = true
	shopResultDescription.Visible = false
	fakeVirusPopup.Visible = false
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

	-- Clicking outside an active text field automatically releases focus.
	local focusedBox = UserInputService:GetFocusedTextBox()
	if focusedBox
		and not inside(webSearchBox)
		and not inside(shopSearchBox)
		and not inside(fishTubeSearch)
		and not inside(channelNameBox) then
		webSearchBox:ReleaseFocus()
		shopSearchBox:ReleaseFocus()
		fishTubeSearch:ReleaseFocus()
		channelNameBox:ReleaseFocus()
	end

	if bankWindow.Visible then
		if inside(bankClose) then
			bankWindow.Visible = false
		end
	elseif browserWindow.Visible then
		if inside(browserBackButton) then
			browserGoBack()
			return
		end
		-- Keep the window control active on every Browser page,
		-- including the Shop product-detail and fish-bowl pages.
		if inside(maximize) then
			toggleBrowserMaximize()
		elseif inside(close) then
			browserWindow.Visible = false
			browserOpen = false
			resetBrowserPage()
			webSearchBox:ReleaseFocus()
			shopSearchBox:ReleaseFocus()
		elseif productDetail.Visible then
			if fakeVirusPopup.Visible and inside(fakeVirusClose) then
				fakeVirusClose:Activate()
			elseif inside(detailBack) then
				showShopListing()
			elseif adPanel.Visible and inside(adClose) then
				adPanel.Visible = false
			elseif adPanel.Visible and inside(adButton) then
				showProduct("bowl")
			elseif purchaseButton.Visible and inside(purchaseButton) then
				attemptPurchase()
			elseif inside(botScamLink) and botScamLink.Visible then
				triggerFakeVirusLink()
			elseif inside(fakeVirusText) and fakeVirusPopup.Visible then
				triggerFakeVirusLink()
			end
		elseif inside(webSearchBox) then
			webSearchBox:CaptureFocus()
		elseif inside(webSearchButton) then
			submitWebSearch()
			webSearchBox:ReleaseFocus()
		elseif inside(shopResult) and searchResults.Visible and shopResult.Visible then
			openShopResult()
			webSearchBox:ReleaseFocus()
		elseif inside(videoResult) and searchResults.Visible and videoResult.Visible then
			openFishTube()
			webSearchBox:ReleaseFocus()
		elseif fishTube.Visible and fishTubeChannel.Visible then
			if inside(channelNameBox) and channelNameBox.Visible then
				channelNameBox:CaptureFocus()
			elseif inside(createChannelButton) and createChannelButton.Visible then
				createChannelButton:Activate()
			elseif inside(uploadVideoButton) and uploadVideoButton.Visible then
				uploadVideoButton:Activate()
			elseif inside(channelBackButton) then
				channelBackButton:Activate()
			end
		elseif fishTube.Visible and fishTubeHome.Visible then
			if inside(fishTubeSearch) then
				fishTubeSearch:CaptureFocus()
			elseif inside(yourChannelButton) then
				showChannelPage()
			else
				for index, card in ipairs(fishVideoButtons) do
					if inside(card) then openFishTubeVideo(index) break end
				end
			end
		elseif fishTube.Visible and fishTubePlayer.Visible and inside(fishTubeBack) then
			fishTubeBack:Activate()
		elseif inside(shopSearchBox) and shopWebsite.Visible then
			shopSearchBox:CaptureFocus()
		elseif fishStoreWebsite.Visible then
			if inside(bettaCard) then showProduct("betta") end
		elseif shopWebsite.Visible then
			if inside(fishStoreButton) then
				shopWebsite.Visible = false
				fishStoreWebsite.Visible = true
				addressText.Text = "https://fishstore.local"
				return
			end
			for _, cardButton in ipairs(productCardButtons) do
				if inside(cardButton) then
					local key = string.gsub(cardButton.Name, "^OpenProduct_", "")
					showProduct(key)
					break
				end
			end
		end
	else
		if inside(browserShortcut) or inside(taskBrowser) then
			bankWindow.Visible = false
			openBrowser()
		elseif inside(bankShortcut) then
			requestEconomyState()
			refreshBank()
			bankWindow.Visible = true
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
		and browserWindow.Visible and productDetail.Visible then
		local scrollAmount = input.Position.Z * 95
		local maxScroll = math.max(0, productDetail.AbsoluteCanvasSize.Y - productDetail.AbsoluteSize.Y)
		productDetail.CanvasPosition = Vector2.new(0, math.clamp(productDetail.CanvasPosition.Y - scrollAmount, 0, maxScroll))
	end
	if input.UserInputType == Enum.UserInputType.MouseWheel
		and browserWindow.Visible and shopWebsite.Visible then
		local scrollAmount = input.Position.Z * 110
		local maxScroll = math.max(0, productGrid.AbsoluteCanvasSize.Y - productGrid.AbsoluteSize.Y)
		productGrid.CanvasPosition = Vector2.new(
			0,
			math.clamp(productGrid.CanvasPosition.Y - scrollAmount, 0, maxScroll)
		)
	end
	if input.UserInputType == Enum.UserInputType.MouseWheel
		and browserWindow.Visible and fishTube.Visible and fishTubeHome.Visible then
		local scrollAmount = input.Position.Z * 100
		local maxScroll = math.max(0, fishTubeHome.AbsoluteCanvasSize.Y - fishTubeHome.AbsoluteSize.Y)
		fishTubeHome.CanvasPosition = Vector2.new(
			0,
			math.clamp(fishTubeHome.CanvasPosition.Y - scrollAmount, 0, maxScroll)
		)
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement
		and humanoid.SeatPart == seat and powered and desktopReady then
		cursorX = math.clamp(cursorX + input.Delta.X*2, 5, WIDTH-5)
		cursorY = math.clamp(cursorY + input.Delta.Y*2, 5, HEIGHT-5)
		setCursor()

		-- Text fields only keep focus while the cursor is over them. Moving
		-- away releases focus automatically, preventing the monitor mouse
		-- from getting stuck in typing mode.
		local focusedBox = UserInputService:GetFocusedTextBox()
		if focusedBox
			and not inside(webSearchBox)
			and not inside(shopSearchBox)
			and not inside(fishTubeSearch)
			and not inside(channelNameBox) then
			webSearchBox:ReleaseFocus()
			shopSearchBox:ReleaseFocus()
			fishTubeSearch:ReleaseFocus()
			channelNameBox:ReleaseFocus()
		end
	end
end)

-- Release browser text focus when leaving the computer.
-- Space also lets the seated player exit if a text field still has focus.
humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
	if humanoid.SeatPart ~= seat then
		webSearchBox:ReleaseFocus()
		shopSearchBox:ReleaseFocus()
		fishTubeSearch:ReleaseFocus()
		channelNameBox:ReleaseFocus()
		cursor.Visible = false
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space and humanoid.SeatPart == seat
		and UserInputService:GetFocusedTextBox() ~= nil then
		webSearchBox:ReleaseFocus()
		shopSearchBox:ReleaseFocus()
		fishTubeSearch:ReleaseFocus()
		channelNameBox:ReleaseFocus()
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
		fishTubeSearch:ReleaseFocus()
		channelNameBox:ReleaseFocus()
		setVisible()
	end
end)

if powered then bootPC() else setVisible() end

RunService.RenderStepped:Connect(function()
	if not powered or not desktopReady then return end
	cursor.Visible = humanoid.SeatPart == seat
end)
