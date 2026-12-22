--!nonstrict
--[[
	Kbar 1.6.1 — a client-side notch bar for Roblox.

	-- the ?t= is the cache buster: a plain URL can hand back the copy GitHub's CDN
	-- cached before the last push, which is how a fresh execute starts an old bar
	loadstring(game:HttpGet("https://raw.githubusercontent.com/Kttyz/Kbar/main/Kbar.lua?t=" .. os.time()))()

	Top centre, flush with the screen edge:
		Indev | 12:00 | 1.6.1      tag and version come from Ver.txt
		the tray, four across: FPS Display, KHub, Free Camera, Ping Display,
		                       Dash!, Load Inf Yield, one blank cell, Click 2 MEOW!
		the arrow, inside the box, bottom right of whatever is showing
	The line is one label at one size, filling the row with TextXAlignment.Center,
	so Roblox centres the run itself; the shut notch is cut from its TextBounds plus
	an equal margin each side, which makes the two gaps the same number.

	Left and right of the notch: the FPS and Ping readouts, off until toggled on.
	Top right: the person orb, the health bar and its red cross, and the K button.
	Tab, or the orb, opens K-Playerlist: the people in the server, the game's own
	leaderstats down the right hand columns when it keeps them (the first as a bare
	value, the second with its own name in front of it), and a row that opens
	Friend request (Remove Friend once they are on your friends list) / Examine Avatar /
	Block / Report Abuse (Roblox's own report menu, with the person already picked).
	Roblox's own list is off.
	The K strip slides out to the left of the K button: ALOG, SHOP, SLIST. SLIST opens a
	list of the place's public servers with head count, ping and location where the API
	gives one; clicking a row joins that server.
	It slides out empty, fades its labels in only once it is fully open, and on the
	way back it fades them out fast before the strip itself closes.
	The notch's own tray fades the same way, in behind the opening and out fast
	before it closes.

	When Ver.txt holds a number newer than this file, a prompt asks whether to
	update and shows what changed, read from clog.txt, in a panel that scrolls once
	the notes run long. Update drops this copy and runs the file at updateUrl; Deny
	keeps this copy for the rest of the game and the prompt never returns.

	Chat commands, prefix k-: k-hop, k-slist, k-alog, k-fc, k-iy, k-hub, k-dash.
	Type one in the chat box and it runs.

	_g.Kbar.notify(title, body) shows a notification, _g.Kbar.destroy() unloads.
]]

local CONFIG = {
	verUrl = "https://raw.githubusercontent.com/Kttyz/Kbar/refs/heads/main/Ver.txt",
	-- what changed in the version Ver.txt is offering. Read only when the update
	-- prompt opens, so the 60 second version poll never pays for it.
	clogUrl = "https://raw.githubusercontent.com/Kttyz/Kbar/refs/heads/main/clog.txt",
	verRefresh = 60,
	statRefresh = 0.5,
	-- how often the friend row re-asks whether a pending request has been accepted
	friendRefresh = 1,
	-- how often Roblox's own health bar and player list are switched off again
	coreGuiRefresh = 0.5,

	startOpen = false,

	notchWidth = 384,
	-- the shut notch is cut from its own info line plus an equal margin each side, so
	-- the text sits dead centre by construction. This is only the floor, so a short
	-- line (a brief tag, a two-digit version) never leaves a stubby bar
	notchWidthClosed = 190,
	notchRadius = 12,
	infoRowHeight = 26,
	trayHeight = 94,
	-- the strip under the shut bar that the arrow sits in, and the gap the row keeps
	-- above itself: the two are the same number, so the text is centred in the band
	chevronHeight = 14,

	cellWidth = 76,
	cellHeight = 38,
	cellPadding = 6,

	sideBoxWidth = 92,
	sideBoxGap = 8,
	-- the FPS and Ping numbers read at 17, a step up from the info line, inside a box
	-- 6px shorter than the shut bar: the number matters more than the box it sits in
	sideValueTextSize = 17,
	sideBoxShorten = 6,

	barWidth = 152,
	barHeight = 12,
	-- the border around the bar, and how far the fill keeps clear of it, so the bar
	-- reads as a well with an edge rather than a painted stripe
	barBorder = 3,
	barPadding = 2,
	crossSize = 15,
	orbSize = 34,
	keySize = 34,
	orbMargin = 16,
	orbTop = 7,
	hideDefaultHealth = true,

	-- 34 key plus 6 of padding above and below: an odd pill height is what left the
	-- K sitting 4px from the top and bottom and 6px from the sides
	menuStripHeight = 46,
	menuStripKey = 34,
	menuStripButton = 62,
	menuStripButtonHeight = 34,
	menuStripGap = 8,
	menuStripPadding = 6,
	menuStripOpenTime = 0.2,
	menuStripFadeIn = 0.14,
	menuStripFadeOut = 0.07,
	menuStripCloseTime = 0.12,

	-- what this file is. Ver.txt is compared against it, and a newer number
	-- there is what puts the update prompt on screen
	runningVersion = "1.6.1",
	-- shown until Ver.txt answers; never a placeholder
	versionFallback = "1.6.1",
	updateUrl = "https://raw.githubusercontent.com/Kttyz/Kbar/refs/heads/main/Kbar.lua",
	-- the tray fades like the K strip does, so nothing pops in at the end
	trayFadeIn = 0.16,
	trayFadeOut = 0.07,

	font = Enum.Font.Code,
	-- Code has no bold cut, and its capital A comes up shorter than the other caps,
	-- so every label gets this face instead: bold, monospaced, even cap heights.
	fontFamily = "rbxasset://fonts/families/RobotoMono.json",
	fontWeight = Enum.FontWeight.Bold,
	textSize = 14,
	smallTextSize = 10,
	-- the tray's two-line labels and the strip's labels, a step up from 12
	buttonTextSize = 13,
	-- the info line is one label at one size: tag, clock and version read the same,
	-- so no piece is visually heavier than its neighbour and the run has no bias
	infoTextSize = 16,
	-- the gap between the pieces of that line, and the margin the shut notch keeps
	infoGap = 6,
	infoPad = 18,
	-- the mini bar: the K itself and the labels beside it
	keyTextSize = 20,
	stripTextSize = 14,
	strokeThickness = 2,

	meowSound = "rbxassetid://134881862056957", -- KHub's startup sound
	clickSound = "rbxassetid://12221976", -- KHub's click sound

	scripts = {
		freecam = "https://raw.githubusercontent.com/Kttyz/Scripts/main/freecam.lua",
		khub = "https://raw.githubusercontent.com/Kttyz/Scripts/main/KHub.lua",
		infyield = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
		alogger = "https://raw.githubusercontent.com/Kttyz/Scripts/main/Alogger.lua",
		dash = "https://raw.githubusercontent.com/Kttyz/Scripts/main/dash.lua",
	},

	colour = {
		background = Color3.fromRGB(10, 11, 12),
		backgroundTop = Color3.fromRGB(24, 26, 29),
		edge = Color3.fromRGB(64, 70, 79),
		text = Color3.fromRGB(236, 238, 241),
		dim = Color3.fromRGB(140, 148, 158),
		dimmer = Color3.fromRGB(116, 124, 133),
		accent = Color3.fromRGB(224, 73, 47),
		green = Color3.fromRGB(88, 214, 120),
		red = Color3.fromRGB(226, 62, 50),
		panel = Color3.fromRGB(36, 36, 37),
		panelTop = Color3.fromRGB(46, 46, 47),
		buttonFill = Color3.fromRGB(255, 255, 255),
	},
}

-- id, label, and what the button says on its two lines
-- eight of them, four across, two rows
local TRAY = {
	{ id = "fps", label = "FPS\nDisplay" },
	{ id = "khub", label = "KHub" },
	{ id = "freecam", label = "Free\nCamera" },
	{ id = "ping", label = "Ping\nDisplay" },
	{ id = "dash", label = "Dash!" },
	{ id = "infyield", label = "Load\nInf Yield" },
	-- one cell kept in the grid for whatever comes next; blank until then
	{ id = "blank1", label = "" },
	{ id = "meow", label = "Click 2\nMEOW!" },
}

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

-- game:HttpGet is an executor global; Studio and vanilla clients do not have it,
-- so fall back to HttpService. Same call shape either way.
--
-- GetAsync's second argument is its own cache switch, and it is worth passing even
-- with the stamp below: a unique URL defeats the CDN, while `true` here defeats the
-- response cache Roblox itself keeps, which keys on the URL the game asked for.
local function httpGet(url)
	local direct = game.HttpGet
	if typeof(direct) == "function" then
		local ok, body = pcall(direct, game, url)
		if ok and body then
			return body
		end
	end
	local okCached, body = pcall(function()
		return HttpService:GetAsync(url, true)
	end)
	if okCached then
		return body
	end
	return HttpService:GetAsync(url)
end

-- A raw GitHub URL is served through a CDN that caches, and an executor's own
-- HttpGet may cache too, so fetching the same URL twice can hand back the copy from
-- before a push. Every read carries a stamp that moves with the clock, which makes
-- each one a different URL and takes the stale copy out of the path. The stamp is
-- seconds plus a live fraction, so two reads inside one second still differ.
local function cacheBust(url)
	local ok, now = pcall(function()
		return os.time()
	end)
	-- seconds for the readable part, and a fraction that moves every frame, so two
	-- reads inside the same second are still two different URLs to the CDN
	local okClock, fine = pcall(function()
		return os.clock()
	end)
	local fraction = okClock and tostring(math.floor((fine % 1) * 100000)) or "0"
	local stamp = (ok and tostring(now) or "0") .. "." .. fraction
	return url .. (string.find(url, "?", 1, true) and "&" or "?") .. "t=" .. stamp
end

local function fetch(url)
	return httpGet(cacheBust(url))
end

local player = Players.LocalPlayer
if not player then
	return
end
local playerGui = player:WaitForChild("PlayerGui")

if _G.Kbar and typeof(_G.Kbar.destroy) == "function" then
	pcall(_G.Kbar.destroy)
end
local previous = playerGui:FindFirstChild("Kbar")
if previous then
	previous:Destroy()
end

local connections = {}
local function track(connection)
	table.insert(connections, connection)
	return connection
end

local transparentRegistry = {}

local function preferredTransparency()
	local ok, value = pcall(function()
		return GuiService.PreferredTransparency
	end)
	if ok and typeof(value) == "number" then
		return value
	end
	return 0
end

local function applyTransparency()
	local pref = preferredTransparency()
	for frame, design in pairs(transparentRegistry) do
		if frame.Parent then
			frame.BackgroundTransparency = design * pref
		else
			transparentRegistry[frame] = nil
		end
	end
end

-- the bold face, resolved once. Font.new is the modern way to ask for a weight;
-- where it is missing the labels keep CONFIG.font and still work.
local BOLD_FACE
pcall(function()
	if typeof(Font) == "table" and Font.new then
		BOLD_FACE = Font.new(CONFIG.fontFamily, CONFIG.fontWeight)
	end
end)

local TEXT_CLASSES = { TextLabel = true, TextButton = true, TextBox = true }

local function make(class, properties, parent)
	local instance = Instance.new(class)
	for key, value in pairs(properties) do
		instance[key] = value
	end
	-- every label in this script is built here, so this is the one place that has to
	-- know about the face: nothing can be drawn and miss it.
	if BOLD_FACE and TEXT_CLASSES[class] then
		local ok = pcall(function()
			instance.FontFace = BOLD_FACE
		end)
		if not ok then
			BOLD_FACE = nil
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(instance, radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius) }, instance)
end

local function stroke(instance, colour, thickness, transparency)
	return make("UIStroke", {
		Color = colour,
		Thickness = thickness or CONFIG.strokeThickness,
		Transparency = transparency or 0.4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, instance)
end

local function panelled(frame, design)
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = design
	transparentRegistry[frame] = design
	return frame
end

local function tween(instance, info, goals)
	local animation = TweenService:Create(instance, info, goals)
	animation:Play()
	return animation
end

local function motionInfo(duration)
	local reduced = false
	pcall(function()
		reduced = GuiService.ReducedMotionEnabled
	end)
	return TweenInfo.new(reduced and 0 or duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

local function label(parent, properties)
	local defaults = {
		BackgroundTransparency = 1,
		Font = CONFIG.font,
		TextSize = CONFIG.textSize,
		TextColor3 = CONFIG.colour.text,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		RichText = false,
	}
	for key, value in pairs(properties or {}) do
		defaults[key] = value
	end
	return make("TextLabel", defaults, parent)
end

----------------------------------------------------------------------
-- sound
----------------------------------------------------------------------

local function playSound(id, volume)
	local ok = pcall(function()
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = volume or 0.7
		sound.Parent = SoundService
		sound:Play()
		sound.Ended:Connect(function()
			sound:Destroy()
		end)
	end)
	return ok
end

----------------------------------------------------------------------
-- notify — the toast from KHub, same shape, same stack
----------------------------------------------------------------------

local notifyGui = make("ScreenGui", {
	Name = "KbarNotifications",
	ResetOnSpawn = false,
	DisplayOrder = 700,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
pcall(function()
	notifyGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
end)
notifyGui.Parent = playerGui
local notifySlot = 0

local function notify(titleText, bodyText, length, muted)
	if not muted then
		playSound(CONFIG.clickSound, 0.5)
	end
	notifySlot += 1
	local slot = notifySlot

	local toast = make("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -18, 1, 18),
		Size = UDim2.fromOffset(272, 92),
		BackgroundColor3 = CONFIG.colour.panel,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, notifyGui)
	corner(toast, 6)
	stroke(toast, CONFIG.colour.edge, 1, 0.55)

	local titlePlate = make("Frame", {
		Name = "TitlePlate",
		Size = UDim2.new(1, 0, 0, 23),
		BackgroundColor3 = CONFIG.colour.panelTop,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, toast)
	corner(titlePlate, 6)

	label(toast, {
		Name = "Title",
		Text = titleText or "Kbar",
		Size = UDim2.new(1, 0, 0, 23),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	})

	label(toast, {
		Name = "Body",
		Text = bodyText or "",
		Position = UDim2.fromOffset(9, 27),
		Size = UDim2.new(1, -18, 1, -33),
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	})

	tween(toast, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -18, 1, -18 - ((slot - 1) * 102)),
	})

	task.delay(length or 4, function()
		if not toast.Parent then
			return
		end
		tween(toast, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
			Position = UDim2.new(1, -18, 1, 18),
		})
		task.wait(0.35)
		if toast.Parent then
			toast:Destroy()
		end
		notifySlot = math.max(notifySlot - 1, 0)
	end)
end

----------------------------------------------------------------------
-- the screen gui
----------------------------------------------------------------------

local gui = make("ScreenGui", {
	Name = "Kbar",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 500,
})

-- the notch is meant to meet the top edge of the screen, so this gui measures from the
-- real edge instead of from under Roblox's top bar. The notch is centred, where Roblox
-- draws nothing of its own. The health bar and orb are insetted by hand below.
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
pcall(function()
	gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
end)

gui.Parent = playerGui
applyTransparency()
track(GuiService:GetPropertyChangedSignal("PreferredTransparency"):Connect(applyTransparency))

----------------------------------------------------------------------
-- the notch
----------------------------------------------------------------------

-- The notch runs above the top edge of the screen, so its own middle is not the middle
-- of what a person sees: the shut bar is the part below the edge. The row therefore sits
-- halfway down THAT band, with the gap above it equal to the strip below it, which puts
-- the line's centre on the band's centre by construction rather than by an eyeballed
-- offset. It costs 7px of height that used to be empty above the text.
local infoTop = CONFIG.chevronHeight / 2
local openHeight = infoTop + CONFIG.infoRowHeight + CONFIG.trayHeight + CONFIG.chevronHeight
local closedHeight = infoTop + CONFIG.infoRowHeight + CONFIG.chevronHeight / 2

-- the cluster is exactly as wide as the notch, so the FPS and Ping boxes hug its edges
-- and slide with it when the tray opens or closes
local cluster = make("Frame", {
	Name = "Cluster",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.fromOffset(CONFIG.startOpen and CONFIG.notchWidth or CONFIG.notchWidthClosed, openHeight + CONFIG.notchRadius),
	BackgroundTransparency = 1,
}, gui)

-- the shape runs above the top edge, so only its bottom corners are rounded
local notch = panelled(make("Frame", {
	Name = "Notch",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, -CONFIG.notchRadius),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = CONFIG.colour.background,
	ClipsDescendants = true,
	ZIndex = 3,
}), 0)
corner(notch, CONFIG.notchRadius)
stroke(notch, CONFIG.colour.edge, CONFIG.strokeThickness, 0.35)
notch.Parent = cluster

local bar = make("Frame", {
	Name = "Bar",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, CONFIG.notchRadius),
	Size = UDim2.new(1, 0, 0, openHeight),
}, notch)

-- info row
local infoRow = make("Frame", {
	Name = "Info",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, infoTop),
	Size = UDim2.new(1, 0, 0, CONFIG.infoRowHeight),
}, bar)

-- The line is three pieces laid out by Roblox in a row that hugs its own width and is
-- centred by its anchor. The tag and the version take the SAME width, whichever of the
-- two is longer, so the clock lands on the notch's centre line exactly and the two end
-- groups are mirror images however long the tag or the number happens to be. That is
-- what makes it read as centred: equal advances on both sides of the middle, not a
-- string whose two ends happen to be different lengths.
local infoRowGroup = make("Frame", {
	Name = "Line",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 0, 1, 0),
	-- the row is exactly as wide as the pieces in it, and that is the width the notch
	-- is cut from: without this it measures zero and the line spills out of the bar
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
}, infoRow)

make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Left,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, CONFIG.infoGap),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, infoRowGroup)

-- what the line says
local infoText = {
	tag = "Indev",
	clock = "00:00",
	version = CONFIG.versionFallback,
}

local function infoPiece(name, text, order, wide)
	local piece = label(infoRowGroup, {
		Name = name,
		Text = text,
		TextSize = CONFIG.infoTextSize,
		TextColor3 = CONFIG.colour.text,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		LayoutOrder = order,
		ZIndex = 4,
	})
	if wide then
		-- a fixed width, height from the text: the box the two ends share
		piece.AutomaticSize = Enum.AutomaticSize.Y
		piece.Size = UDim2.fromOffset(0, 0)
	else
		piece.AutomaticSize = Enum.AutomaticSize.XY
		piece.Size = UDim2.fromOffset(0, 0)
	end
	return piece
end

local tagLabel = infoPiece("Tag", infoText.tag, 1, true)
local separatorOne = infoPiece("Separator1", "|", 2, false)
separatorOne.TextColor3 = CONFIG.colour.dimmer
local clockLabel = infoPiece("Clock", infoText.clock, 3, false)
local separatorTwo = infoPiece("Separator2", "|", 4, false)
separatorTwo.TextColor3 = CONFIG.colour.dimmer
local versionLabel = infoPiece("Version", infoText.version, 5, true)

local function composeInfo()
	tagLabel.Text = infoText.tag
	clockLabel.Text = infoText.clock
	versionLabel.Text = infoText.version
	-- the two end groups take the wider of the two, so the row is symmetric about the
	-- clock: a long tag widens the version's box to match it, and the other way round
	local endWidth = math.max(tagLabel.TextBounds.X, versionLabel.TextBounds.X)
	if endWidth > 0 then
		tagLabel.Size = UDim2.fromOffset(endWidth, 0)
		versionLabel.Size = UDim2.fromOffset(endWidth, 0)
	end
end

composeInfo()

-- the row's own width, measured by Roblox from the pieces it holds
local function infoWidthNow()
	local ok, size = pcall(function()
		return infoRowGroup.AbsoluteSize.X
	end)
	if ok and typeof(size) == "number" and size == size then
		return size
	end
	return 0
end

-- set once the notch and its widths exist, further down: a longer tag or version
-- re-cuts a shut notch around the text it now holds
local relayoutNotch

track(infoRowGroup:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if relayoutNotch then
		relayoutNotch()
	end
end))

-- the tray, four across
local tray = make("Frame", {
	Name = "Tray",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, infoTop + CONFIG.infoRowHeight),
	Size = UDim2.new(1, 0, 0, CONFIG.trayHeight),
	Visible = CONFIG.startOpen,
}, bar)

make("UIGridLayout", {
	CellSize = UDim2.fromOffset(CONFIG.cellWidth, CONFIG.cellHeight),
	CellPadding = UDim2.fromOffset(CONFIG.cellPadding, CONFIG.cellPadding),
	FillDirectionMaxCells = 4,
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	StartCorner = Enum.StartCorner.TopLeft,
}, tray)

local handlers = {}

local function press(buttonId)
	local handler = handlers[buttonId]
	if typeof(handler) == "function" then
		local ok, err = pcall(handler)
		if not ok then
			warn("[Kbar] " .. buttonId .. " failed: " .. tostring(err))
		end
		return true
	end
	return false
end

-- every tray button paints from one number, so the tray fades as a whole the way
-- the K strip does, instead of popping in on the last frame of the size tween
local trayItems = {}
local trayFade = CONFIG.startOpen and 1 or 0
local paintTray

for index, entry in ipairs(TRAY) do
	local button = make("TextButton", {
		Name = entry.id,
		Text = entry.label,
		Font = CONFIG.font,
		TextSize = CONFIG.buttonTextSize,
		TextColor3 = Color3.fromRGB(215, 220, 226),
		TextTransparency = 1,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundColor3 = CONFIG.colour.buttonFill,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = index,
		ZIndex = 4,
	}, tray)
	corner(button, 8)
	local buttonStroke = stroke(button, CONFIG.colour.buttonFill, CONFIG.strokeThickness, 1)

	local item = { button = button, stroke = buttonStroke, hovered = false }
	table.insert(trayItems, item)

	track(button.MouseEnter:Connect(function()
		item.hovered = true
		paintTray()
	end))
	track(button.MouseLeave:Connect(function()
		item.hovered = false
		paintTray()
	end))
	track(button.Activated:Connect(function()
		tween(buttonStroke, motionInfo(0.12), {
			Color = CONFIG.colour.accent,
			Transparency = 0.15,
		})
		task.delay(0.28, function()
			if button.Parent then
				buttonStroke.Color = CONFIG.colour.buttonFill
				paintTray()
			end
		end)
		press(entry.id)
	end))
end

-- how solid a tray button is at full fade: the faint fill and border it has
-- always drawn, and the brighter pair it takes under the pointer
local TRAY_FILL = 0.04
local TRAY_HOVER_FILL = 0.1
local TRAY_STROKE = 0.18
local TRAY_HOVER_STROKE = 0.34

local trayToken = 0

paintTray = function()
	for _, item in ipairs(trayItems) do
		local fill = item.hovered and TRAY_HOVER_FILL or TRAY_FILL
		local edge = item.hovered and TRAY_HOVER_STROKE or TRAY_STROKE
		item.button.TextTransparency = 1 - trayFade
		item.button.BackgroundTransparency = 1 - fill * trayFade
		item.stroke.Transparency = 1 - edge * trayFade
	end
end

-- walks the tray's fade to a goal, a frame at a time. A newer open or close takes
-- over by bumping the token, so an interrupted fade never fights the next one.
local function fadeTray(goal, duration)
	trayToken += 1
	local token = trayToken
	local from = trayFade
	local start = os.clock()
	local span = motionInfo(duration).Time
	task.spawn(function()
		while true do
			if token ~= trayToken then
				return
			end
			local alpha = span > 0 and math.min((os.clock() - start) / span, 1) or 1
			trayFade = from + (goal - from) * alpha
			paintTray()
			if alpha >= 1 then
				return
			end
			task.wait()
		end
	end)
end

paintTray()

-- the chevron is a full-width strip that sits under the shut bar's text, and under the
-- tray when the notch is open. The arrow is centred in it, both ways.
local chevron = make("TextButton", {
	Name = "Chevron",
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.fromOffset(
		0,
		CONFIG.startOpen and (infoTop + CONFIG.infoRowHeight + CONFIG.trayHeight) or (closedHeight - CONFIG.chevronHeight)
	),
	Size = UDim2.new(1, 0, 0, CONFIG.chevronHeight),
	BackgroundTransparency = 1,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 5,
}, bar)

local chevronPlate = make("Frame", {
	Name = "Plate",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.fromOffset(40, CONFIG.chevronHeight - 2),
	BackgroundColor3 = CONFIG.colour.buttonFill,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 5,
}, chevron)
corner(chevronPlate, 7)

local arrow = make("Frame", {
	Name = "Arrow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.fromOffset(13, 8),
	BackgroundTransparency = 1,
	ZIndex = 6,
}, chevron)

local arrowLegs = {}
local function arrowLeg(xFraction, degrees)
	local leg = make("Frame", {
		Name = "Leg",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(xFraction, 0, 1, 0),
		Size = UDim2.fromOffset(2, 9),
		Rotation = degrees,
		BackgroundColor3 = CONFIG.colour.dim,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, arrow)
	corner(leg, 1)
	table.insert(arrowLegs, leg)
	return leg
end
arrowLeg(0.28, 40)
arrowLeg(0.72, -40)

local trayOpen = CONFIG.startOpen

-- the notch closes to the width of its own info row plus a margin, and never past
-- the ceiling in CONFIG: the text is never clipped and never leaves a wide gap
local function closedWidth()
	return math.max(CONFIG.notchWidthClosed, infoWidthNow() + CONFIG.infoPad * 2)
end

-- the width the notch is settled at or travelling to. Laying the row out again
-- compares against this, so a pass mid-tween cannot snap the notch to its target.
local lastClosedWidth = -1

-- the one tween that owns the cluster's width. Ver.txt can land inside the closing
-- tween, and a tween left running would write its stale goal over the width the new
-- text asked for, leaving the shut notch permanently a few pixels too wide.
local clusterTween

-- which open or close owns the shape right now: a close that is still fading the
-- tray must not be overtaken by a newer open, and an open must not be shrunk by the
-- delayed half of a close it interrupted
local openToken = 0

-- the shape's own move: width, height, the chevron and the arrow
local function moveShape(open)
	local targetWidth = open and CONFIG.notchWidth or closedWidth()
	if not open then
		lastClosedWidth = targetWidth
	end
	if clusterTween then
		pcall(function()
			clusterTween:Cancel()
		end)
	end
	clusterTween = tween(cluster, motionInfo(0.2), {
		Size = UDim2.fromOffset(
			targetWidth,
			(open and openHeight or closedHeight) + CONFIG.notchRadius
		),
	})
	tween(chevron, motionInfo(0.2), {
		Position = UDim2.new(
			0,
			0,
			0,
			open and (infoTop + CONFIG.infoRowHeight + CONFIG.trayHeight) or (closedHeight - CONFIG.chevronHeight)
		),
	})
	-- closed the arrow points down, into the tray; open it flips up, back to the bar
	tween(arrow, motionInfo(0.2), { Rotation = open and 0 or 180 })
	for _, leg in ipairs(arrowLegs) do
		tween(leg, motionInfo(0.2), {
			BackgroundColor3 = open and CONFIG.colour.text or CONFIG.colour.dim,
		})
	end
end

local function setOpen(open)
	trayOpen = open
	openToken += 1
	local token = openToken
	if open then
		-- opening: the shape moves first and the buttons fade in behind it, so a
		-- label is never seen through the moving edge
		tray.Visible = true
		moveShape(true)
		task.delay(motionInfo(0.2).Time, function()
			if token == openToken and trayOpen then
				fadeTray(1, CONFIG.trayFadeIn)
			end
		end)
	else
		-- closing is the other way round, and this is the point of it: the buttons are
		-- gone BEFORE the shape starts to move. Starting the shrink and the fade on the
		-- same frame left live buttons sitting inside a bar that was already closing.
		fadeTray(0, CONFIG.trayFadeOut)
		task.delay(CONFIG.trayFadeOut, function()
			if token ~= openToken or trayOpen then
				return
			end
			tray.Visible = false
			moveShape(false)
		end)
	end
end

-- a shut notch stays exactly as wide as the text it is showing: the version can
-- come back longer than the one this file shipped with, and the tag is whatever
-- Ver.txt says. Guarded so setting the same width twice cannot bounce.
relayoutNotch = function()
	if trayOpen then
		return
	end
	local width = closedWidth()
	if width == lastClosedWidth then
		return
	end
	lastClosedWidth = width
	if clusterTween then
		pcall(function()
			clusterTween:Cancel()
		end)
		clusterTween = nil
	end
	cluster.Size = UDim2.fromOffset(width, closedHeight + CONFIG.notchRadius)
end

setOpen(CONFIG.startOpen)

track(chevron.MouseEnter:Connect(function()
	tween(chevronPlate, motionInfo(0.12), { BackgroundTransparency = 0.9 })
end))
track(chevron.MouseLeave:Connect(function()
	tween(chevronPlate, motionInfo(0.12), { BackgroundTransparency = 1 })
end))
track(chevron.Activated:Connect(function()
	setOpen(not trayOpen)
end))

----------------------------------------------------------------------
-- the fps and ping readouts, flanking the notch
----------------------------------------------------------------------

-- the FPS and Ping boxes sit just short of the shut bar's bottom edge: the number got
-- bigger and the box got shorter, so this is 6px less tall than the bar it flanks
local SIDE_BOX_HEIGHT = CONFIG.infoRowHeight + CONFIG.chevronHeight + CONFIG.notchRadius - CONFIG.sideBoxShorten
local SIDE_TITLE_TOP = CONFIG.notchRadius
local SIDE_TITLE_HEIGHT = 10
local SIDE_VALUE_TOP = SIDE_TITLE_TOP + SIDE_TITLE_HEIGHT + 1
local SIDE_VALUE_HEIGHT = SIDE_BOX_HEIGHT - SIDE_VALUE_TOP

local function sideBox(name, title, side)
	local frame = panelled(make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(side == "left" and 1 or 0, 0),
		Position = side == "left" and UDim2.new(0, -CONFIG.sideBoxGap, 0, -CONFIG.notchRadius)
			or UDim2.new(1, CONFIG.sideBoxGap, 0, -CONFIG.notchRadius),
		Size = UDim2.fromOffset(CONFIG.sideBoxWidth, SIDE_BOX_HEIGHT),
		BackgroundColor3 = CONFIG.colour.background,
		ClipsDescendants = false,
		Visible = false,
		ZIndex = 3,
	}), 0)
	corner(frame, CONFIG.notchRadius)
	stroke(frame, CONFIG.colour.edge, CONFIG.strokeThickness, 0.35)
	frame.Parent = cluster

	label(frame, {
		Name = "Title",
		Text = title,
		TextColor3 = CONFIG.colour.dimmer,
		TextSize = CONFIG.smallTextSize,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, SIDE_TITLE_TOP),
		Size = UDim2.new(1, -8, 0, SIDE_TITLE_HEIGHT),
		ZIndex = 4,
	})

	local value = label(frame, {
		Name = "Value",
		Text = "0",
		TextSize = CONFIG.sideValueTextSize,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, SIDE_VALUE_TOP),
		Size = UDim2.new(1, -8, 0, SIDE_VALUE_HEIGHT),
		ZIndex = 4,
	})

	return frame, value
end

local fpsBox, fpsValue = sideBox("Fps", "FPS", "left")
local pingBox, pingValue = sideBox("Ping", "Ping", "right")

----------------------------------------------------------------------
-- health bar, its red cross, the person orb and the K button
----------------------------------------------------------------------

local orbY = CONFIG.orbTop
local orbCentre = orbY + CONFIG.orbSize / 2

-- everything on the right is measured off the right edge, right to left:
-- orb, gap, health bar, gap, red cross, gap, K button
local orbRight = CONFIG.orbMargin
local barRight = orbRight + CONFIG.orbSize + 10
local barLeft = barRight + CONFIG.barWidth
local crossRight = barLeft + 8
local crossLeft = crossRight + CONFIG.crossSize
-- 6, the same gap the strip keeps inside itself, so the K reads as evenly spaced from
-- the cross as it is from the pill's own edge
local keyRight = crossLeft + 6

local healthBar = panelled(make("Frame", {
	Name = "Health",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -barRight, 0, orbCentre),
	Size = UDim2.fromOffset(CONFIG.barWidth, CONFIG.barHeight),
	BackgroundColor3 = Color3.fromRGB(28, 30, 33),
	ClipsDescendants = true,
	ZIndex = 3,
}), 0)
stroke(healthBar, CONFIG.colour.edge, CONFIG.barBorder, 0.35)
healthBar.Parent = gui

-- the fill keeps clear of the border on every side, so the border reads as a rim
-- around the bar instead of a line drawn on top of the fill's own edge
make("UIPadding", {
	PaddingTop = UDim.new(0, CONFIG.barPadding),
	PaddingBottom = UDim.new(0, CONFIG.barPadding),
	PaddingLeft = UDim.new(0, CONFIG.barPadding),
	PaddingRight = UDim.new(0, CONFIG.barPadding),
}, healthBar)

local healthFill = make("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = CONFIG.colour.green,
	BorderSizePixel = 0,
	ZIndex = 4,
}, healthBar)

-- The fill's colour is read off the fraction it shows: full health is green, and
-- every point lost walks the bar down through greenish yellow, yellow and orange to
-- red. One ramp, read in one place, so a gain walks it back up the same way.
local HEALTH_RAMP = {
	{ at = 0.00, colour = Color3.fromRGB(226, 62, 50) },
	{ at = 0.25, colour = Color3.fromRGB(245, 130, 40) },
	{ at = 0.50, colour = Color3.fromRGB(240, 208, 60) },
	{ at = 0.68, colour = Color3.fromRGB(188, 219, 74) },
	{ at = 1.00, colour = Color3.fromRGB(88, 214, 120) },
}

local function healthColour(fraction)
	fraction = math.clamp(fraction, 0, 1)
	local lower = HEALTH_RAMP[1]
	for index = 2, #HEALTH_RAMP do
		local upper = HEALTH_RAMP[index]
		if fraction <= upper.at then
			local span = upper.at - lower.at
			local alpha = span > 0 and (fraction - lower.at) / span or 0
			return lower.colour:Lerp(upper.colour, alpha)
		end
		lower = upper
	end
	return HEALTH_RAMP[#HEALTH_RAMP].colour
end

-- the red cross sits just left of the bar
local cross = make("Frame", {
	Name = "Cross",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -crossRight, 0, orbCentre),
	Size = UDim2.fromOffset(CONFIG.crossSize, CONFIG.crossSize),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, gui)

-- a white plus sits behind the red one, 2px larger on every side, so the cross reads
-- as a red shape with a white edge instead of a shape that vanishes against the sky
make("Frame", {
	Name = "OutlineVertical",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.34, 4, 1, 4),
	BackgroundColor3 = CONFIG.colour.buttonFill,
	BorderSizePixel = 0,
	ZIndex = 3,
}, cross)
make("Frame", {
	Name = "OutlineHorizontal",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 4, 0.34, 4),
	BackgroundColor3 = CONFIG.colour.buttonFill,
	BorderSizePixel = 0,
	ZIndex = 3,
}, cross)

make("Frame", {
	Name = "Vertical",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.34, 0, 1, 0),
	BackgroundColor3 = CONFIG.colour.red,
	BorderSizePixel = 0,
	ZIndex = 4,
}, cross)
make("Frame", {
	Name = "Horizontal",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 0, 0.34, 0),
	BackgroundColor3 = CONFIG.colour.red,
	BorderSizePixel = 0,
	ZIndex = 4,
}, cross)

local orb = make("TextButton", {
	Name = "People",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -orbRight, 0, orbY),
	Size = UDim2.fromOffset(CONFIG.orbSize, CONFIG.orbSize),
	Text = "",
	AutoButtonColor = false,
	BackgroundColor3 = CONFIG.colour.background,
	ZIndex = 3,
}, gui)
corner(orb, CONFIG.orbSize / 2)
stroke(orb, CONFIG.colour.edge, CONFIG.strokeThickness, 0.35)

local glyph = make("Frame", {
	Name = "Glyph",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(18, 18),
	BackgroundTransparency = 1,
	ZIndex = 4,
}, orb)

local head = make("Frame", {
	Name = "Head",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 1),
	Size = UDim2.fromOffset(8, 8),
	BackgroundColor3 = CONFIG.colour.accent,
	BorderSizePixel = 0,
	ZIndex = 5,
}, glyph)
corner(head, 4)

local shoulders = make("Frame", {
	Name = "Shoulders",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 11),
	Size = UDim2.fromOffset(16, 8),
	BackgroundColor3 = CONFIG.colour.accent,
	BorderSizePixel = 0,
	ZIndex = 5,
}, glyph)
corner(shoulders, 4)

-- the K button is created with the pill below, so it can sit inside it

-- health follows the local character, and rebinds on respawn
local healthConnection = nil

-- Roblox's own health bar, off: this gui draws one instead. It is asked again while the
-- bar is loaded rather than once at startup: the CoreScripts can ignore the call while
-- they are still coming up, and a respawn or the game itself can switch the bar back on.
local function hideCoreHealth()
	local enabled = true
	pcall(function()
		enabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Health)
	end)
	if enabled == false then
		return
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)
end

local function bindHealth(character)
	if healthConnection then
		healthConnection:Disconnect()
		healthConnection = nil
	end
	healthFill.Size = UDim2.fromScale(0, 1)
	if not character then
		return
	end
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid then
		return
	end
	if CONFIG.hideDefaultHealth then
		pcall(function()
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end)
		-- zero distance hides the bar over their head as well as the corner one
		pcall(function()
			humanoid.HealthDisplayDistance = 0
		end)
	end
	local function update()
		if not humanoid.Parent then
			return
		end
		local maxHealth = math.max(humanoid.MaxHealth, 1)
		local fraction = math.clamp(humanoid.Health / maxHealth, 0, 1)
		healthFill.Size = UDim2.fromScale(fraction, 1)
		healthFill.BackgroundColor3 = healthColour(fraction)
	end
	update()
	healthConnection = humanoid.HealthChanged:Connect(update)
	track(humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update))
end

hideCoreHealth()
bindHealth(player.Character)
track(player.CharacterAdded:Connect(function(character)
	bindHealth(character)
	task.delay(1, hideCoreHealth)
end))

----------------------------------------------------------------------
-- the K strip
----------------------------------------------------------------------

-- the strip grows out of the left of the K button, so its buttons are uncovered
-- in place rather than a panel dropping onto the screen
local STRIP = {
	{ id = "alog", text = "ALOG" },
	{ id = "hop", text = "SHOP" },
	{ id = "slist", text = "SLIST" },
}

-- closed, the pill is the K alone; open, it is the K plus every button
local stripClosedWidth = CONFIG.menuStripPadding * 2 + CONFIG.menuStripKey

-- A button is as wide as its own word needs, never narrower than the base width: a
-- longer word is not squeezed into the same 62px, which would push it out over its
-- neighbour. Roboto Mono bold at 14 is a shade under 8.4px a character.
local function stripWidthFor(text)
	return math.max(CONFIG.menuStripButton, math.ceil(#text * 8.4) + 12)
end

local stripWidths = {}
local stripOpenWidth = stripClosedWidth
for index, entry in ipairs(STRIP) do
	stripWidths[index] = stripWidthFor(entry.text)
	stripOpenWidth += stripWidths[index] + CONFIG.menuStripGap
end

-- where a button sits, measured from the pill's right edge at the open width. That
-- number never changes: the right edge is pinned, so growing the pill leftward
-- uncovers the buttons where they already are. A list layout would re-place every
-- one of them every frame the width moved, which is the squirming this removes.
local function buttonOffsetFromRight(index)
	local offset = CONFIG.menuStripPadding
	for other = index + 1, #STRIP do
		offset += stripWidths[other] + CONFIG.menuStripGap
	end
	return offset
end

local menuOpen = false
local menuToken = 0
local stripItems = {}

-- how far the strip is out, and how solid its labels are, both 0..1. The
-- animation writes these two numbers every frame and drawStrip paints from
-- them, so an interrupted open can be closed from wherever it got to.
local stripFill = 0
local stripFade = 0

-- the pill's right edge is pinned where the K sits, so every pixel it grows
-- comes out of its left side and the buttons slide out from under the K
local strip = panelled(make("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -keyRight, 0, orbCentre),
	Size = UDim2.fromOffset(stripClosedWidth, CONFIG.menuStripHeight),
	BackgroundColor3 = CONFIG.colour.background,
	ClipsDescendants = true,
	Visible = true,
	ZIndex = 8,
}), 0)
corner(strip, 10)
local stripStroke = stroke(strip, CONFIG.colour.edge, CONFIG.strokeThickness, 0.35)
strip.Parent = gui

-- nothing here uses a layout or padding: both would re-place every button each
-- frame the width moved, and the whole point is that the buttons stand still
local keyButton = make("TextButton", {
	Name = "MenuKey",
	Text = "K",
	Font = CONFIG.font,
	TextSize = CONFIG.keyTextSize,
	TextColor3 = CONFIG.colour.text,
	AutoButtonColor = false,
	BackgroundColor3 = CONFIG.colour.buttonFill,
	BackgroundTransparency = 0.94,
	BorderSizePixel = 0,
	-- pinned to the left edge, so the K rides out with the pill and back
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, CONFIG.menuStripPadding, 0.5, 0),
	Size = UDim2.fromOffset(CONFIG.menuStripKey, CONFIG.menuStripKey),
	LayoutOrder = 0,
	ZIndex = 9,
}, strip)
corner(keyButton, 8)
local keyStroke = stroke(keyButton, CONFIG.colour.edge, CONFIG.strokeThickness, 0.4)

local function drawStrip()
	strip.Size = UDim2.fromOffset(
		stripClosedWidth + (stripOpenWidth - stripClosedWidth) * stripFill,
		CONFIG.menuStripHeight
	)
	for _, item in ipairs(stripItems) do
		item.button.TextTransparency = 1 - stripFade
		item.button.BackgroundTransparency = 1 - 0.85 * stripFade
		item.stroke.Transparency = 1 - 0.45 * stripFade
	end
end

-- walks one number to `goal` over `duration`, a frame at a time, and paints
-- through drawStrip as it goes. Returns false the moment a newer open or close
-- takes over, so an interrupted animation never lands on top of the next one.
local function animate(duration, goal, get, set)
	-- `from` is read once: alpha is the fraction of the whole move, so applying
	-- it to a value that is already moving would race ahead of the clock
	local from = get()
	local start = os.clock()
	local token = menuToken
	-- TweenInfo's length is .Time; there is no .Duration on it
	local span = motionInfo(duration).Time
	while true do
		if token ~= menuToken then
			return false
		end
		local elapsed = os.clock() - start
		local alpha = span > 0 and math.min(elapsed / span, 1) or 1
		set(from + (goal - from) * alpha)
		if alpha >= 1 then
			return true
		end
		task.wait()
	end
end

local setMenuOpen

for index, entry in ipairs(STRIP) do
	local button = make("TextButton", {
		Name = entry.id,
		Text = entry.text,
		Font = CONFIG.font,
		TextSize = CONFIG.stripTextSize,
		TextColor3 = CONFIG.colour.text,
		TextTransparency = 1,
		AutoButtonColor = false,
		BackgroundColor3 = CONFIG.colour.panelTop,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		-- pinned to the right edge at the offset it holds when the pill is fully
		-- open: the growing pill uncovers it there, it never slides or squashes
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -buttonOffsetFromRight(index), 0.5, 0),
		Size = UDim2.fromOffset(stripWidths[index], CONFIG.menuStripButtonHeight),
		-- hidden while the pill is shut: the rightmost button's box reaches into
		-- the closed pill and would eat clicks meant for the K
		Visible = false,
		LayoutOrder = index + 1,
		ZIndex = 9,
	}, strip)
	corner(button, 6)
	local buttonStroke = stroke(button, CONFIG.colour.edge, 2, 1)

	table.insert(stripItems, { button = button, stroke = buttonStroke })

	track(button.MouseEnter:Connect(function()
		if stripFade < 0.5 then
			return
		end
		tween(buttonStroke, motionInfo(0.1), { Transparency = 0.3 })
	end))
	track(button.MouseLeave:Connect(function()
		buttonStroke.Transparency = 1 - 0.45 * stripFade
	end))
	track(button.Activated:Connect(function()
		if not menuOpen then
			return
		end
		setMenuOpen(false)
		press(entry.id)
	end))
end

setMenuOpen = function(open)
	open = not not open
	if menuOpen == open then
		return
	end
	menuOpen = open
	menuToken += 1

	tween(keyStroke, motionInfo(0.15), {
		Color = open and CONFIG.colour.accent or CONFIG.colour.edge,
		Transparency = open and 0.15 or 0.35,
	})

	local function runFill(duration, goal)
		return animate(duration, goal, function()
			return stripFill
		end, function(value)
			stripFill = value
			drawStrip()
		end)
	end

	local function runFade(duration, goal)
		return animate(duration, goal, function()
			return stripFade
		end, function(value)
			stripFade = value
			drawStrip()
		end)
	end

	-- the buttons only take clicks while the pill is out
	local function setStripHit(enabled)
		for _, item in ipairs(stripItems) do
			item.button.Visible = enabled
		end
	end

	if open then
		setStripHit(true)
		task.spawn(function()
			-- the pill grows with its labels fully invisible, so its edge is never seen
			-- cutting across one, and only then do the four fade in together where they
			-- already are. Two beats instead of two things at once, which is what read
			-- as the labels rearranging themselves while they appeared.
			if not runFill(CONFIG.menuStripOpenTime, 1) then
				return
			end
			runFade(CONFIG.menuStripFadeIn, 1)
		end)
	else
		task.spawn(function()
			-- out fast, then the pill closes behind it
			if not runFade(CONFIG.menuStripFadeOut, 0) then
				return
			end
			if runFill(CONFIG.menuStripCloseTime, 0) then
				setStripHit(false)
			end
		end)
	end
end

drawStrip()

----------------------------------------------------------------------
-- features
----------------------------------------------------------------------

local fpsEnabled = false
local pingEnabled = false

local frameCount = 0
local frameTime = 0
local fpsReading = 0

track(RunService.RenderStepped:Connect(function(delta)
	frameCount += 1
	frameTime += delta
	if frameTime >= CONFIG.statRefresh then
		fpsReading = math.floor(frameCount / frameTime + 0.5)
		frameCount = 0
		frameTime = 0
	end
end))

local function currentPing()
	local ok, value = pcall(function()
		return player:GetNetworkPing()
	end)
	if ok and typeof(value) == "number" and value == value then
		return math.floor(value * 1000 + 0.5)
	end
	local okStats, stats = pcall(function()
		return game:GetService("Stats")
	end)
	if okStats and stats then
		local okItem, item = pcall(function()
			return stats.Network.ServerStatsItem["Data Ping"]
		end)
		if okItem and item then
			local okValue, ping = pcall(function()
				return item:GetValue()
			end)
			if okValue and typeof(ping) == "number" then
				return math.floor(ping + 0.5)
			end
		end
	end
	return 0
end

task.spawn(function()
	while true do
		fpsValue.Text = fpsEnabled and tostring(fpsReading) or ""
		if pingEnabled then
			pingValue.Text = tostring(currentPing())
		else
			pingValue.Text = ""
		end
		task.wait(math.max(CONFIG.statRefresh, 0.25))
	end
end)

local function setFpsDisplay(on)
	fpsEnabled = on
	fpsBox.Visible = on
	notify("FPS Display", on and "Enabled" or "Disabled")
end

local function setPingDisplay(on)
	pingEnabled = on
	pingBox.Visible = on
	notify("Ping Display", on and "Enabled" or "Disabled")
end

local function runScript(name, url)
	notify(name, "Loading " .. name)
	task.spawn(function()
		local ok, err = pcall(function()
			local source = fetch(url)
			if typeof(loadstring) == "function" then
				local chunk = loadstring(source)
				if not chunk then
					error("loadstring returned nothing")
				end
				chunk()
				return
			end
			-- Studio clients have no loadstring: compile it as a real LocalScript instead
			local holder = Instance.new("LocalScript")
			holder.Name = name .. "Script"
			holder.Source = source
			holder.Parent = playerGui
		end)
		if not ok then
			warn("[Kbar] " .. name .. ": " .. tostring(err))
			notify(name, "Failed to load")
		end
	end)
end

----------------------------------------------------------------------
-- K-Playerlist
----------------------------------------------------------------------

-- Roblox's own list is turned off and this one takes its place; Tab opens it, and so
-- does the orb. A row is a person in the server. When the game keeps leaderstats the
-- right hand columns show those values, the first as a bare number and the second with
-- its own name in front of it, and the panel is the wide one; a game that keeps none
-- gets the narrow layout with no column at all.
-- The panel is a size you can drag, and everything inside it is drawn from one number:
-- the scale. A wider panel is not just a wider box, it is a bigger one, so the names,
-- the faces, the row heights and the gaps all grow with it. Dragging the grip moves one
-- axis at a time: sideways changes the width (which is the scale), up and down changes
-- how many rows show.
local PL_TITLE_HEIGHT = 24
local PL_BASE_WIDTH = 206
local PL_MIN_WIDTH = 172
local PL_MAX_WIDTH = 460
local PL_PAD = 8
local PL_BASE_ROW = 32
local PL_BASE_GAP = 6
local PL_MIN_ROWS = 3
local PL_MAX_ROWS = 14
local PL_GRIP = 16
-- how far the pointer has to travel before the drag picks a direction. Until it does,
-- nothing moves, so a pull that was meant to be straight down never nudges the width.
local PL_DRAG_LOCK = 3
-- the strip kept clear on the right for the scrollbar, so the rows stop short of the
-- border instead of running over it
local PL_SCROLL_SPACE = 6

local playerScale = 1
local playerRowsWanted = 8

-- every measurement the list draws with, from that one scale
local function plMetrics()
	local scale = playerScale
	return {
		scale = scale,
		row = math.max(20, math.floor(PL_BASE_ROW * scale + 0.5)),
		gap = math.max(2, math.floor(PL_BASE_GAP * scale + 0.5)),
		avatar = math.max(12, math.floor(20 * scale + 0.5)),
		name = math.max(9, math.floor(12 * scale + 0.5)),
		handle = math.max(8, math.floor(10 * scale + 0.5)),
		element = math.max(36, math.floor(58 * scale + 0.5)),
		-- the second column carries its own name, so it needs room for the word as well
		-- as the number: "Sparkles 7" is a wider thing than "7"
		element2 = math.max(56, math.floor(96 * scale + 0.5)),
		pad = math.max(5, math.floor(PL_PAD * scale + 0.5)),
	}
end

local function plWidth()
	return math.floor(PL_BASE_WIDTH * playerScale + 0.5)
end

-- only as tall as the people in it, up to the rows it shows; a server of one is one
-- row and a floor of three, so the panel never collapses to a stub
local function plHeight(rows, m)
	rows = math.clamp(rows, PL_MIN_ROWS, PL_MAX_ROWS)
	return PL_TITLE_HEIGHT + m.pad + rows * (m.row + m.gap) - m.gap + m.pad
end

local playerListHome = UDim2.new(1, -CONFIG.orbMargin, 0, CONFIG.orbTop + CONFIG.orbSize + 6)

local playerList = panelled(make("Frame", {
	Name = "PlayerList",
	AnchorPoint = Vector2.new(1, 0),
	Position = playerListHome,
	Size = UDim2.fromOffset(PL_BASE_WIDTH, plHeight(8, plMetrics())),
	BackgroundColor3 = CONFIG.colour.background,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 12,
}), 0)
corner(playerList, 10)
stroke(playerList, CONFIG.colour.edge, CONFIG.strokeThickness, 0.25)
playerList.Parent = gui

local playerTitlePlate = make("Frame", {
	Name = "TitlePlate",
	Size = UDim2.new(1, 0, 0, PL_TITLE_HEIGHT),
	BackgroundColor3 = CONFIG.colour.backgroundTop,
	BorderSizePixel = 0,
	ZIndex = 13,
}, playerList)
corner(playerTitlePlate, 10)

label(playerTitlePlate, {
	Name = "Title",
	Text = "K-Playerlist",
	TextSize = 13,
	TextColor3 = CONFIG.colour.red,
	Size = UDim2.new(1, 0, 1, 0),
	ZIndex = 14,
})

-- the list itself: inset from every edge, so the whole area a person sees sits inside
-- the border rather than on top of it
local playerRows = make("ScrollingFrame", {
	Name = "Rows",
	Position = UDim2.fromOffset(PL_PAD, PL_TITLE_HEIGHT + PL_PAD),
	Size = UDim2.new(1, -(PL_PAD * 2 + PL_SCROLL_SPACE), 1, -(PL_TITLE_HEIGHT + PL_PAD * 2)),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = CONFIG.colour.edge,
	ScrollBarImageTransparency = 0.4,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ZIndex = 13,
}, playerList)

make("UIListLayout", {
	Padding = UDim.new(0, PL_BASE_GAP),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, playerRows)

-- the grip: a corner mark that says the panel can be dragged, and the drag itself
local playerGrip = make("TextButton", {
	Name = "Resize",
	Text = "",
	AutoButtonColor = false,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -2, 1, -2),
	Size = UDim2.fromOffset(PL_GRIP, PL_GRIP),
	ZIndex = 15,
}, playerList)
for index = 1, 2 do
	make("Frame", {
		Name = "Mark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4 - (index - 1) * 5, 1, -4 - (index - 1) * 5),
		Size = UDim2.fromOffset(7, 1),
		Rotation = -45,
		BackgroundColor3 = CONFIG.colour.dim,
		BorderSizePixel = 0,
		ZIndex = 16,
	}, playerGrip)
end

-- The game's own counters, in the order the game made them. A row shows one or two:
-- the first as a bare value at the right edge, the second one step left with its own
-- name in front of it, so a column reading "7" and a column reading "Sparkles 7" say
-- different things instead of both being a number with no label.
local function playerElements(target)
	local stats = target:FindFirstChild("leaderstats")
	if not stats then
		return {}
	end
	local found = {}
	for _, child in ipairs(stats:GetChildren()) do
		if found[1] and found[2] then
			break
		end
		local kind = child.ClassName
		if kind == "IntValue" or kind == "NumberValue" or kind == "StringValue" or kind == "BoolValue" then
			local ok, value = pcall(function()
				return child.Value
			end)
			if ok and value ~= nil then
				table.insert(found, { name = child.Name, value = tostring(value) })
			end
		end
	end
	return found
end

-- the menu a row opens: the same four things Roblox's own list offers, drawn here
local MENU_WIDTH = 236
local MENU_HEADER = 52
local MENU_BUTTON = 30
local PLAYER_ACTIONS = {
	{ id = "friend", label = "Friend request" },
	{ id = "examine", label = "Examine Avatar" },
	{ id = "block", label = "Block" },
	{ id = "report", label = "Report Abuse" },
}
local playerMenu = nil
local playerMenuTarget = nil

local function closePlayerMenu()
	if playerMenu then
		playerMenu:Destroy()
		playerMenu = nil
	end
	playerMenuTarget = nil
end

local function avatarImage(target, kind, size)
	local ok, image = pcall(function()
		return Players:GetUserThumbnailAsync(target.UserId, kind, size)
	end)
	if ok and typeof(image) == "string" and image ~= "" then
		return image
	end
	return nil
end

-- where a thing really sits, answering a zero point rather than throwing when the
-- question cannot be asked (a gui that has not been laid out yet, a harness that has
-- no layout at all)
local function absolutePoint(instance)
	local ok, position = pcall(function()
		return instance.AbsolutePosition
	end)
	if ok and position then
		return position
	end
	return Vector2.new(0, 0)
end

local function openPlayerMenu(target, row)
	closePlayerMenu()
	-- the friend row's two faces: Remove Friend once the local player and this person
	-- are really friends, Friend request until then (a request nobody accepted stays
	-- that way). GetFriendStatus is the question the core player list itself asks; it
	-- yields, so it only ever runs in a task. The IsFriendsWith pair is the fallback
	-- for a client that does not carry it.
	local function isFriendNow()
		local ok, status = pcall(function()
			return player:GetFriendStatus(target)
		end)
		if ok and status ~= nil then
			return status == Enum.FriendStatus.Friend
		end
		local okFriends, answer = pcall(function()
			if typeof(player.IsFriendsWithAsync) == "function" then
				return player:IsFriendsWithAsync(target.UserId)
			end
			return player:IsFriendsWith(target.UserId)
		end)
		return okFriends and answer == true
	end

	-- the friend row follows the friendship: it reads Remove Friend only once the two
	-- of them really are friends, so a request that was sent but never accepted leaves
	-- it on Friend request. Checked when the menu opens and then on a slow timer, so an
	-- acceptance that lands while the menu is still up turns the row over by itself.
	local function watchFriendButton(button, menu)
		task.spawn(function()
			while playerMenu == menu and button.Parent do
				local friend = isFriendNow()
				if playerMenu ~= menu or not button.Parent then
					return
				end
				button.Text = friend and "Remove Friend" or "Friend request"
				task.wait(CONFIG.friendRefresh)
			end
		end)
	end

	-- Examine Avatar is Roblox's own avatar inspect menu, the one the core player list
	-- opens: GuiService owns it, and it shows the player's whole avatar rather than a
	-- bigger drawing of their face.
	local function examineAvatar()
		local ok = pcall(function()
			pcall(function()
				GuiService:CloseInspectMenu()
			end)
			GuiService:InspectPlayerFromUserId(target.UserId)
		end)
		if not ok then
			notify("K-Playerlist", "Examine Avatar is not available here", nil, true)
		end
	end

	-- Roblox has no StarterGui prompt for the report form: the real Report Abuse menu
	-- is part of the client's own RobloxGui modules. Reaching that module through
	-- CoreGui is what opens the genuine report dialog with this player already picked.
	local function reportPlayer()
		local ok, opened = pcall(function()
			local roots = {}
			local okCore, core = pcall(function()
				return game:GetService("CoreGui")
			end)
			if okCore and core then
				table.insert(roots, core)
			end
			-- executors that hide CoreGui hand it back through gethui instead
			if typeof(gethui) == "function" then
				local okHui, hui = pcall(gethui)
				if okHui and hui then
					table.insert(roots, hui)
				end
			end
			for _, root in ipairs(roots) do
				local robloxGui = root:FindFirstChild("RobloxGui")
				local modules = robloxGui and robloxGui:FindFirstChild("Modules")
				local dialog = modules and modules:FindFirstChild("TrustAndSafety")
				if dialog then
					local trustAndSafety = require(dialog)
					if typeof(trustAndSafety) == "table" and typeof(trustAndSafety.openReportDialogForPlayer) == "function" then
						trustAndSafety.openReportDialogForPlayer(target, "KbarPlayerlist")
						return true
					end
				end
			end
			return false
		end)
		if not ok or not opened then
			warn("[Kbar] report menu unavailable: " .. tostring(opened))
			notify("K-Playerlist", "Report Abuse is not available here", nil, true)
		end
	end

	local anchorPoint = absolutePoint(gui)
	local rowPoint = absolutePoint(row)
	local menu = panelled(make("Frame", {
		Name = "PlayerMenu",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(
			absolutePoint(playerList).X - anchorPoint.X - 6,
			rowPoint.Y - anchorPoint.Y
		),
		Size = UDim2.fromOffset(MENU_WIDTH, MENU_HEADER + #PLAYER_ACTIONS * (MENU_BUTTON + 2) + 6),
		BackgroundColor3 = CONFIG.colour.background,
		ClipsDescendants = true,
		ZIndex = 20,
	}), 0)
	corner(menu, 10)
	stroke(menu, CONFIG.colour.edge, CONFIG.strokeThickness, 0.2)
	menu.Parent = gui
	playerMenu = menu
	playerMenuTarget = target

	local band = make("Frame", {
		Name = "Band",
		Size = UDim2.new(1, 0, 0, MENU_HEADER),
		BackgroundColor3 = CONFIG.colour.panel,
		BorderSizePixel = 0,
		ZIndex = 21,
	}, menu)
	corner(band, 10)

	local avatar = make("ImageLabel", {
		Name = "Avatar",
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = CONFIG.colour.backgroundTop,
		BorderSizePixel = 0,
		Image = "",
		ZIndex = 22,
	}, band)
	corner(avatar, 6)
	stroke(avatar, CONFIG.colour.edge, 2, 0.3)

	label(band, {
		Name = "Name",
		Text = target.DisplayName,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(56, 9),
		Size = UDim2.new(1, -64, 0, 16),
		ZIndex = 22,
	})
	label(band, {
		Name = "Handle",
		Text = "@" .. target.Name,
		TextSize = 11,
		TextColor3 = CONFIG.colour.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(56, 25),
		Size = UDim2.new(1, -64, 0, 14),
		ZIndex = 22,
	})

	task.spawn(function()
		local image = avatarImage(target, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		if image and avatar.Parent then
			avatar.Image = image
		end
	end)

	local friendButton = nil
	for index, action in ipairs(PLAYER_ACTIONS) do
		local button = make("TextButton", {
			Name = action.id,
			Text = action.label,
			Font = CONFIG.font,
			TextSize = 12,
			TextColor3 = CONFIG.colour.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
			BackgroundColor3 = CONFIG.colour.buttonFill,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(8, MENU_HEADER + 3 + (index - 1) * (MENU_BUTTON + 2)),
			Size = UDim2.new(1, -16, 0, MENU_BUTTON),
			ZIndex = 21,
		}, menu)
		corner(button, 6)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 9),
		}, button)

		button.MouseEnter:Connect(function()
			button.BackgroundTransparency = 0.9
		end)
		button.MouseLeave:Connect(function()
			button.BackgroundTransparency = 1
		end)
		if action.id == "friend" then
			friendButton = button
		end

		button.Activated:Connect(function()
			if action.id == "friend" then
				-- read the live relationship rather than trusting the label, which can
				-- lag a moment behind an acceptance
				local core = isFriendNow() and "PromptUnfriend" or "PromptSendFriendRequest"
				local ok = pcall(function()
					StarterGui:SetCore(core, target)
				end)
				if not ok then
					notify("K-Playerlist", action.label .. " is not available here", nil, true)
				end
				-- the menu stays up so the row can turn into Remove Friend the moment the
				-- other person accept; the watcher opened with the menu keeps checking
				return
			end
			if action.id == "examine" then
				examineAvatar()
				closePlayerMenu()
				return
			end
			if action.id == "report" then
				reportPlayer()
				closePlayerMenu()
				return
			end
			local ok = pcall(function()
				StarterGui:SetCore("PromptBlockPlayer", target)
			end)
			if not ok then
				notify("K-Playerlist", action.label .. " is not available here", nil, true)
			end
			closePlayerMenu()
		end)
	end
	if friendButton then
		watchFriendButton(friendButton, menu)
	end
end

local elementLabels = {}
-- every row's parts, kept so a drag can re-measure what is already on screen instead
-- of destroying the list and building it again on every mouse movement
local playerRowParts = {}

local function clearPlayerRows()
	for _, child in ipairs(playerRows:GetChildren()) do
		if child:IsA("TextButton") and child.Name ~= "Resize" then
			child:Destroy()
		end
	end
	playerRowParts = {}
	elementLabels = {}
end

-- puts the panel, and everything already inside it, at the current scale. Called on
-- every frame of a drag, so it only writes numbers: no instancing, no thumbnails.
local function applyPlayerLayout()
	local m = plMetrics()
	local rows = math.clamp(#playerRowParts, PL_MIN_ROWS, playerRowsWanted)
	playerList.Size = UDim2.fromOffset(plWidth(), plHeight(rows, m))

	playerRows.Position = UDim2.fromOffset(m.pad, PL_TITLE_HEIGHT + m.pad)
	playerRows.Size = UDim2.new(1, -(m.pad * 2 + PL_SCROLL_SPACE), 1, -(PL_TITLE_HEIGHT + m.pad * 2))

	local layout = playerRows:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.Padding = UDim.new(0, m.gap)
	end

	local nameHeight = math.ceil(m.name * 1.3)
	local handleHeight = math.ceil(m.handle * 1.3)
	for _, parts in ipairs(playerRowParts) do
		local row = parts.row
		if row.Parent then
			local textX = m.pad * 2 + m.avatar
			local top = math.max(1, math.floor((m.row - nameHeight - handleHeight) / 2))
			local reserve = m.pad + (parts.element and m.element or 0)
				+ (parts.element2 and m.element2 or 0)
			row.Size = UDim2.new(1, 0, 0, m.row)

			parts.avatar.Position = UDim2.fromOffset(m.pad, math.floor((m.row - m.avatar) / 2))
			parts.avatar.Size = UDim2.fromOffset(m.avatar, m.avatar)

			parts.name.TextSize = m.name
			parts.name.Position = UDim2.fromOffset(textX, top)
			parts.name.Size = UDim2.new(1, -(textX + reserve), 0, nameHeight)

			parts.handle.TextSize = m.handle
			parts.handle.Position = UDim2.fromOffset(textX, top + nameHeight)
			parts.handle.Size = UDim2.new(1, -(textX + reserve), 0, handleHeight)

			if parts.element then
				parts.element.TextSize = math.max(8, math.floor(11 * m.scale + 0.5))
				parts.element.Position = UDim2.new(1, -m.pad, 0, top)
				parts.element.Size = UDim2.fromOffset(m.element - m.pad, nameHeight + handleHeight)
			end
			if parts.element2 then
				parts.element2.TextSize = math.max(8, math.floor(11 * m.scale + 0.5))
				parts.element2.Position = UDim2.new(1, -(m.element + m.pad), 0, top)
				parts.element2.Size = UDim2.fromOffset(m.element2 - m.pad, nameHeight + handleHeight)
			end
		end
	end
end

local function rebuildPlayerRows()
	local people = Players:GetPlayers()
	-- alphabetical by the name a person reads, which is the display name; two people
	-- who share one fall back to the username, so the order never shuffles
	table.sort(people, function(a, b)
		local an = string.lower(tostring(a.DisplayName or a.Name))
		local bn = string.lower(tostring(b.DisplayName or b.Name))
		if an == bn then
			return string.lower(a.Name) < string.lower(b.Name)
		end
		return an < bn
	end)

	local wide = false
	for _, target in ipairs(people) do
		if playerElements(target)[1] ~= nil then
			wide = true
			break
		end
	end

	clearPlayerRows()

	for index, target in ipairs(people) do
		local m = plMetrics()
		local row = make("TextButton", {
			Name = "Row_" .. tostring(target.UserId),
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = CONFIG.colour.backgroundTop,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, m.row),
			LayoutOrder = index,
			ZIndex = 14,
		}, playerRows)
		corner(row, 6)
		stroke(row, CONFIG.colour.edge, 2, 0.25)

		-- each person's own face sits beside their own name, which is where the mockup
		-- puts it: not a caption row above the list
		local face = make("ImageLabel", {
			Name = "Avatar",
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = CONFIG.colour.backgroundTop,
			BorderSizePixel = 0,
			Image = "",
			ZIndex = 15,
		}, row)
		corner(face, 4)
		stroke(face, CONFIG.colour.edge, 1, 0.35)
		local faceOwner = target
		task.spawn(function()
			local image = avatarImage(faceOwner, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
			if image and face.Parent then
				face.Image = image
			end
		end)

		local nameLabel = label(row, {
			Name = "Display",
			Text = target.DisplayName,
			TextSize = 12,
			TextColor3 = CONFIG.colour.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(32, 3),
			Size = UDim2.new(1, -34, 0, 13),
			ZIndex = 15,
		})
		local handleLabel = label(row, {
			Name = "HandleLine",
			Text = "@" .. target.Name,
			TextSize = 10,
			TextColor3 = CONFIG.colour.dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(32, 16),
			Size = UDim2.new(1, -34, 0, 12),
			ZIndex = 15,
		})

		local parts = { row = row, avatar = face, name = nameLabel, handle = handleLabel }

		if wide then
			local counters = playerElements(target)
			local primary = counters[1]
			local secondary = counters[2]
			local element = label(row, {
				Name = "Element",
				Text = primary and primary.value or "",
				TextSize = 11,
				TextColor3 = CONFIG.colour.dim,
				TextXAlignment = Enum.TextXAlignment.Right,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 9),
				Size = UDim2.fromOffset(58 - 8, 14),
				ZIndex = 15,
			})
			parts.element = element
			local pair = { primary = element }
			if secondary then
				-- the second one says what it is: "Sparkles 7", not another bare 7
				pair.secondary = label(row, {
					Name = "Element2",
					Text = secondary.name .. " " .. secondary.value,
					TextSize = 11,
					TextColor3 = CONFIG.colour.dimmer,
					TextXAlignment = Enum.TextXAlignment.Right,
					TextTruncate = Enum.TextTruncate.AtEnd,
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -66, 0, 9),
					Size = UDim2.fromOffset(96 - 8, 14),
					ZIndex = 15,
				})
				parts.element2 = pair.secondary
			end
			elementLabels[target.UserId] = pair
		end

		table.insert(playerRowParts, parts)

		-- these live and die with the row, so they are not tracked: destroying the row
		-- disconnects them, and a rebuild would otherwise stack one set per second
		row.MouseEnter:Connect(function()
			row.BackgroundTransparency = 0.35
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundTransparency = 0.55
		end)
		row.Activated:Connect(function()
			-- pressing the same person again closes their menu; pressing another moves it
			if playerMenuTarget == target then
				closePlayerMenu()
				return
			end
			openPlayerMenu(target, row)
		end)
	end

	applyPlayerLayout()
end

-- Dragging the grip, one direction per drag. Width is the scale and height is how many
-- rows show, so a pull that moved both at once changed the text size and the row count
-- together and nobody could aim it. The first few pixels decide: whichever of sideways
-- or up-down the pointer travels further in owns the drag, and the other number is left
-- exactly as it was for the rest of the pull. The panel is anchored at its top right
-- corner, so pulling the grip left and down makes it bigger.
local dragState = nil

track(playerGrip.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	closePlayerMenu()
	dragState = {
		x = input.Position.X,
		y = input.Position.Y,
		width = plWidth(),
		height = playerList.Size.Y.Offset,
		axis = nil,
	}
end))

track(UserInputService.InputChanged:Connect(function(input)
	if not dragState then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local dx = input.Position.X - dragState.x
	local dy = input.Position.Y - dragState.y
	if not dragState.axis then
		-- not far enough to tell which way this was meant yet
		if math.abs(dx) < PL_DRAG_LOCK and math.abs(dy) < PL_DRAG_LOCK then
			return
		end
		dragState.axis = math.abs(dx) >= math.abs(dy) and "x" or "y"
	end
	if dragState.axis == "x" then
		local width = math.clamp(dragState.width - dx, PL_MIN_WIDTH, PL_MAX_WIDTH)
		playerScale = width / PL_BASE_WIDTH
	else
		local m = plMetrics()
		local rows = math.floor((dragState.height + dy - PL_TITLE_HEIGHT - m.pad * 2 + m.gap)
			/ (m.row + m.gap) + 0.5)
		playerRowsWanted = math.clamp(rows, PL_MIN_ROWS, PL_MAX_ROWS)
	end
	applyPlayerLayout()
end))

track(UserInputService.InputEnded:Connect(function(input)
	if not dragState then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	dragState = nil
	rebuildPlayerRows()
end))

-- the panel slides in from the right edge and back out to it; a new open or close
-- takes over from the one in flight instead of fighting it
local playerSlideToken = 0

local function playerOffscreen()
	return UDim2.new(1, -CONFIG.orbMargin + plWidth() + 12, 0, playerListHome.Y.Offset)
end

-- set once the SLIST panel below exists: opening the player list folds the server
-- list away, so the two panels never sit on top of each other
local setServerListOpen
local serverListPanel

local function setPlayerListOpen(open)
	open = not not open
	if open and setServerListOpen then
		setServerListOpen(false)
	end
	playerSlideToken += 1
	local token = playerSlideToken
	if open then
		rebuildPlayerRows()
		playerList.Visible = true
		playerList.Position = playerOffscreen()
		tween(playerList, motionInfo(0.24), { Position = playerListHome })
	else
		closePlayerMenu()
		tween(playerList, motionInfo(0.18), { Position = playerOffscreen() })
		task.delay(0.2, function()
			if token == playerSlideToken then
				playerList.Visible = false
			end
		end)
	end
end

local function togglePlayerList()
	setPlayerListOpen(not playerList.Visible)
end

-- Roblox's own list off, ours on. The core call has to be repeated after a respawn,
-- the same way the health bar is.
local function hideCorePlayerList()
	local enabled = true
	pcall(function()
		enabled = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
	end)
	if enabled == false then
		return
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
end
hideCorePlayerList()
track(player.CharacterAdded:Connect(function()
	task.delay(1, hideCorePlayerList)
end))

-- Roblox puts its own health bar and player list back whenever it feels like it: on a
-- respawn, when a game touches the CoreGui, or after the first call was ignored. Both
-- are switched off again on a slow timer, for as long as this bar is loaded.
task.spawn(function()
	while gui.Parent do
		hideCoreHealth()
		hideCorePlayerList()
		task.wait(CONFIG.coreGuiRefresh)
	end
end)

pcall(function()
	track(Players.PlayerAdded:Connect(function()
		if playerList.Visible then
			rebuildPlayerRows()
		end
	end))
	track(Players.PlayerRemoving:Connect(function()
		if playerList.Visible then
			rebuildPlayerRows()
		end
	end))
end)

----------------------------------------------------------------------
-- SLIST: the public servers of this place
----------------------------------------------------------------------

do
	-- Public servers of this place, as the Roblox games API answers them: each entry is
	-- a job id, its head count, its ping in ms, and a location field only when the API
	-- happens to carry one (it does not today, so the column reads "—" until it does).
	local joinedServers = {}

	local function trimJobId(value)
		if typeof(value) ~= "string" then
			return ""
		end
		return string.lower(string.match(value, "^%s*(.-)%s*$") or "")
	end

	local function currentJobId()
		local ok, id = pcall(function()
			return game.JobId
		end)
		if not ok then
			return ""
		end
		return trimJobId(id)
	end

	local function fetchServers()
		local raw = fetch(
			"https://games.roblox.com/v1/games/"
				.. tostring(game.PlaceId)
				.. "/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true"
		)
		local body = HttpService:JSONDecode(raw)
		local servers = {}
		if type(body) == "table" and type(body.data) == "table" then
			for _, entry in ipairs(body.data) do
				if type(entry) == "table" and type(entry.id) == "string" and entry.id ~= "" then
					local place = entry.location or entry.region or entry.dataCenter or entry.datacenter
					table.insert(servers, {
						id = entry.id,
						playing = tonumber(entry.playing) or 0,
						maxPlayers = tonumber(entry.maxPlayers) or 0,
						ping = tonumber(entry.ping),
						location = type(place) == "string" and place ~= "" and place or nil,
					})
				end
			end
		end
		return servers
	end

	local function joinServer(serverId)
		joinedServers[trimJobId(serverId)] = true
		TeleportService:TeleportToPlaceInstance(game.PlaceId, serverId, player)
	end

	-- server hop, the method Infinite Yield uses. The server this player is already in is
	-- never a candidate: the public list can hand it back like any other, and a hop that
	-- lands in the room it started from is no hop at all.
	local function serverHop()
		notify("SHOP", "Switching servers")
		task.spawn(function()
			local ok, err = pcall(function()
				local jobId = currentJobId()
				local candidates = {}
				for _, server in ipairs(fetchServers()) do
					local id = trimJobId(server.id)
					local joinable = server.maxPlayers <= 0 or server.playing < server.maxPlayers
					if id ~= "" and id ~= jobId and not joinedServers[id] and joinable then
						table.insert(candidates, server.id)
					end
				end
				if #candidates > 0 then
					joinServer(candidates[math.random(1, #candidates)])
					return
				end
				notify("SHOP", "No server found. Try again later.")
			end)
			if not ok then
				warn("[Kbar] server hop: " .. tostring(err))
				notify("SHOP", "No server found. Try again later.")
			end
		end)
	end

local SLIST_WIDTH = 320
local SLIST_TITLE_HEIGHT = 24
local SLIST_STATUS_HEIGHT = 20
local SLIST_ROW_HEIGHT = 30
local SLIST_GAP = 4
local SLIST_PAD = 8
local SLIST_VISIBLE_ROWS = 8

serverListPanel = panelled(make("Frame", {
	Name = "ServerList",
	AnchorPoint = Vector2.new(1, 0),
	Position = playerListHome,
	Size = UDim2.fromOffset(
		SLIST_WIDTH,
		SLIST_TITLE_HEIGHT + SLIST_STATUS_HEIGHT + SLIST_VISIBLE_ROWS * (SLIST_ROW_HEIGHT + SLIST_GAP) - SLIST_GAP + SLIST_PAD
	),
	BackgroundColor3 = CONFIG.colour.background,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 12,
}), 0)
corner(serverListPanel, 10)
stroke(serverListPanel, CONFIG.colour.edge, CONFIG.strokeThickness, 0.25)
serverListPanel.Parent = gui

local serverListTitle = make("Frame", {
	Name = "TitlePlate",
	Size = UDim2.new(1, 0, 0, SLIST_TITLE_HEIGHT),
	BackgroundColor3 = CONFIG.colour.backgroundTop,
	BorderSizePixel = 0,
	ZIndex = 13,
}, serverListPanel)
corner(serverListTitle, 10)

label(serverListTitle, {
	Name = "Title",
	Text = "SLIST",
	TextSize = 13,
	TextColor3 = CONFIG.colour.red,
	Size = UDim2.new(1, 0, 1, 0),
	ZIndex = 14,
})

local serverListRefresh = make("TextButton", {
	Name = "Refresh",
	Text = "Refresh",
	Font = CONFIG.font,
	TextSize = 11,
	TextColor3 = CONFIG.colour.text,
	AutoButtonColor = false,
	BackgroundColor3 = CONFIG.colour.buttonFill,
	BackgroundTransparency = 0.94,
	BorderSizePixel = 0,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -6, 0.5, 0),
	Size = UDim2.fromOffset(58, SLIST_TITLE_HEIGHT - 8),
	ZIndex = 15,
}, serverListTitle)
corner(serverListRefresh, 5)
local serverListRefreshStroke = stroke(serverListRefresh, CONFIG.colour.edge, 2, 0.4)

local serverListStatus = label(serverListPanel, {
	Name = "Status",
	Text = "",
	TextSize = 11,
	TextColor3 = CONFIG.colour.dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(SLIST_PAD + 2, SLIST_TITLE_HEIGHT),
	Size = UDim2.new(1, -(SLIST_PAD * 2 + 2), 0, SLIST_STATUS_HEIGHT),
	ZIndex = 14,
})

-- the rows: player count, ping, and where the server is when the API says so
local serverListScroller = make("ScrollingFrame", {
	Name = "Servers",
	Position = UDim2.fromOffset(SLIST_PAD, SLIST_TITLE_HEIGHT + SLIST_STATUS_HEIGHT),
	Size = UDim2.new(1, -SLIST_PAD * 2, 1, -(SLIST_TITLE_HEIGHT + SLIST_STATUS_HEIGHT + SLIST_PAD)),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = CONFIG.colour.edge,
	ScrollBarImageTransparency = 0.4,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ZIndex = 13,
}, serverListPanel)

make("UIListLayout", {
	Padding = UDim.new(0, SLIST_GAP),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, serverListScroller)

local serverListToken = 0

local function clearServerRows()
	for _, child in ipairs(serverListScroller:GetChildren()) do
		if child.ClassName == "TextButton" then
			child:Destroy()
		end
	end
end

local function pingText(reading)
	if typeof(reading) == "number" and reading == reading then
		return tostring(math.floor(reading + 0.5)) .. " ms"
	end
	return "—"
end

local function addServerRow(server, order)
	local row = make("TextButton", {
		Name = "Server_" .. tostring(order),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = CONFIG.colour.backgroundTop,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, SLIST_ROW_HEIGHT),
		LayoutOrder = order,
		ZIndex = 14,
	}, serverListScroller)
	corner(row, 6)
	stroke(row, CONFIG.colour.edge, 2, 0.25)

	label(row, {
		Name = "Players",
		Text = tostring(server.playing) .. "/" .. tostring(server.maxPlayers),
		TextSize = 11,
		TextColor3 = CONFIG.colour.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.fromOffset(56, SLIST_ROW_HEIGHT),
		ZIndex = 15,
	})
	label(row, {
		Name = "Ping",
		Text = pingText(server.ping),
		TextSize = 11,
		TextColor3 = CONFIG.colour.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(68, 0),
		Size = UDim2.fromOffset(56, SLIST_ROW_HEIGHT),
		ZIndex = 15,
	})
	label(row, {
		Name = "Location",
		Text = server.location or "—",
		TextSize = 11,
		TextColor3 = CONFIG.colour.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(128, 0),
		Size = UDim2.new(1, -136, 0, SLIST_ROW_HEIGHT),
		ZIndex = 15,
	})

	-- these live and die with the row, so they are not tracked: destroying the row
	-- disconnects them, and a refresh would otherwise stack one set per fetch
	row.MouseEnter:Connect(function()
		row.BackgroundTransparency = 0.35
	end)
	row.MouseLeave:Connect(function()
		row.BackgroundTransparency = 0.55
	end)
	row.Activated:Connect(function()
		notify("SLIST", "Joining server")
		local ok = pcall(function()
			joinServer(server.id)
		end)
		if not ok then
			notify("SLIST", "Could not join that server")
		end
		setServerListOpen(false)
	end)
end

local function refreshServerList()
	serverListToken += 1
	local token = serverListToken
	clearServerRows()
	serverListStatus.Text = "Loading servers..."
	task.spawn(function()
		local ok, servers = pcall(fetchServers)
		if token ~= serverListToken or not serverListPanel.Visible then
			return
		end
		if not ok then
			warn("[Kbar] server list: " .. tostring(servers))
			serverListStatus.Text = "Could not load servers"
			return
		end
		local jobId = currentJobId()
		local shown = 0
		for _, server in ipairs(servers) do
			local id = trimJobId(server.id)
			-- the server this player is in is left off the list: every row can be joined
			if id ~= "" and id ~= jobId then
				shown += 1
				addServerRow(server, shown)
			end
		end
		if shown == 0 then
			serverListStatus.Text = "No servers found"
		else
			serverListStatus.Text = tostring(shown) .. (shown == 1 and " server" or " servers")
		end
	end)
end

setServerListOpen = function(open)
	open = not not open
	if serverListPanel.Visible == open then
		return
	end
	if open then
		-- one panel at a time: the playerlist and SLIST share the same corner
		if playerList.Visible then
			setPlayerListOpen(false)
		end
		closePlayerMenu()
		serverListPanel.Visible = true
		refreshServerList()
	else
		serverListPanel.Visible = false
		serverListToken += 1
		clearServerRows()
	end
end

local function toggleServerList()
	setServerListOpen(not serverListPanel.Visible)
end

track(serverListRefresh.MouseEnter:Connect(function()
	tween(serverListRefreshStroke, motionInfo(0.1), { Transparency = 0.2 })
end))
track(serverListRefresh.MouseLeave:Connect(function()
	serverListRefreshStroke.Transparency = 0.4
end))
track(serverListRefresh.Activated:Connect(function()
	refreshServerList()
end))

	handlers.hop = serverHop
	handlers.slist = function()
		toggleServerList()
	end
end

-- the element column is a live counter in most games, so it is refreshed in place
-- rather than through a rebuild, which would throw away every row's hover state
task.spawn(function()
	while true do
		if playerList.Visible then
			for userId, pair in pairs(elementLabels) do
				local target = Players:GetPlayerByUserId(userId)
				if target then
					local counters = playerElements(target)
					local primary = counters[1]
					local secondary = counters[2]
					if pair.primary and pair.primary.Parent then
						pair.primary.Text = primary and primary.value or ""
					end
					if pair.secondary and pair.secondary.Parent then
						pair.secondary.Text = secondary and (secondary.name .. " " .. secondary.value) or ""
					end
				end
			end
		end
		task.wait(0.5)
	end
end)

handlers.fps = function()
	setFpsDisplay(not fpsEnabled)
end
handlers.ping = function()
	setPingDisplay(not pingEnabled)
end
handlers.freecam = function()
	runScript("Free Camera", CONFIG.scripts.freecam)
end
handlers.khub = function()
	runScript("KHub", CONFIG.scripts.khub)
end
handlers.dash = function()
	runScript("Dash", CONFIG.scripts.dash)
end
handlers.infyield = function()
	runScript("Inf Yield", CONFIG.scripts.infyield)
end
handlers.meow = function()
	playSound(CONFIG.meowSound, 0.8)
	notify("Click 2 MEOW!", "Meow", nil, true)
end
handlers.alog = function()
	runScript("Audio Logger", CONFIG.scripts.alogger)
end

----------------------------------------------------------------------
-- chat commands, k- prefix
----------------------------------------------------------------------

local COMMANDS = {
	["k-hop"] = { title = "SHOP", run = handlers.hop },
	["k-slist"] = { title = "SLIST", run = handlers.slist },
	["k-alog"] = { title = "Audio Logger", run = handlers.alog },
	["k-fc"] = { title = "Free Camera", run = handlers.freecam },
	["k-iy"] = { title = "Inf Yield", run = handlers.infyield },
	["k-hub"] = { title = "KHub", run = handlers.khub },
	["k-dash"] = { title = "Dash", run = handlers.dash },
}

local lastCommand = nil
local lastCommandAt = 0

local function commandName(text)
	if typeof(text) ~= "string" then
		return nil
	end
	return string.match(string.lower(text), "^%s*(.-)%s*$")
end

-- does this text name a command, without running it: the chat hook uses it to
-- decide whether the message should be swallowed
local function isCommand(text)
	local name = commandName(text)
	return name ~= nil and COMMANDS[name] ~= nil
end

-- returns true when the text was a command
local function runCommand(text)
	local name = commandName(text)
	if name == nil then
		return false
	end
	local entry = COMMANDS[name]
	if not entry then
		return false
	end
	local now = os.clock()
	-- one message can arrive down both chat paths; run it once
	if name == lastCommand and now - lastCommandAt < 0.4 then
		return true
	end
	lastCommand = name
	lastCommandAt = now
	task.spawn(entry.run)
	return true
end

local function bindCommands()
	-- Chatted fires whichever chat system the game runs, so it is the path that
	-- is always there
	track(player.Chatted:Connect(function(text)
		runCommand(text)
	end))

	-- this hook only hides the command from the chat log. It is optional, so its
	-- failure is reported rather than thrown
	local okHook = pcall(function()
		if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
			return
		end
		local previousCallback = TextChatService.OnIncomingMessage
		TextChatService.OnIncomingMessage = function(message)
			local properties = nil
			if typeof(previousCallback) == "function" then
				local ok, result = pcall(previousCallback, message)
				if ok then
					properties = result
				end
			end
			local source = message.TextSource
			if source and source.UserId == player.UserId and isCommand(message.Text) then
				properties = properties or Instance.new("TextChatMessageProperties")
				properties.Text = ""
				return properties
			end
			return properties
		end
	end)
	if not okHook then
		warn("[Kbar] commands will show in chat")
	end
end

-- the person orb opens and closes the playerlist
track(orb.Activated:Connect(togglePlayerList))
track(orb.MouseEnter:Connect(function()
	tween(glyph, motionInfo(0.12), { Size = UDim2.fromOffset(21, 21) })
end))
track(orb.MouseLeave:Connect(function()
	tween(glyph, motionInfo(0.12), { Size = UDim2.fromOffset(18, 18) })
end))

-- the K button opens and closes its menu
track(keyButton.MouseEnter:Connect(function()
	tween(keyButton, motionInfo(0.1), { BackgroundTransparency = 0.84 })
end))
track(keyButton.MouseLeave:Connect(function()
	tween(keyButton, motionInfo(0.1), { BackgroundTransparency = 0.94 })
end))
track(keyButton.Activated:Connect(function()
	setMenuOpen(not menuOpen)
end))

-- K toggles the menu, Tab the playerlist, Escape closes whichever is open
track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.K then
		setMenuOpen(not menuOpen)
	elseif input.KeyCode == Enum.KeyCode.Tab then
		togglePlayerList()
	elseif input.KeyCode == Enum.KeyCode.Escape then
		if playerMenu then
			closePlayerMenu()
		elseif serverListPanel.Visible then
			setServerListOpen(false)
		elseif playerList.Visible then
			setPlayerListOpen(false)
		elseif menuOpen then
			setMenuOpen(false)
		end
	end
end))

----------------------------------------------------------------------
-- clock and version
----------------------------------------------------------------------

-- DateTime gives the player's own local time, which is what a clock in the corner
-- should show. os.date is the fallback for executors that hide DateTime, and a
-- raw os.time stamp is the last resort, so the label never sits on a placeholder.
local function localClock()
	-- FormatLocalTime already answers in the player's own zone, and it takes a
	-- strftime pattern. Putting ToLocalTime() in front of it returns something
	-- with no such method, and "HH:mm" is not a pattern, so the clock never moved.
	local okDate, text = pcall(function()
		return DateTime.now():FormatLocalTime("%H:%M", "en-us")
	end)
	if okDate and typeof(text) == "string" and string.match(text, "^%d%d:%d%d$") then
		return text
	end
	local okOs, dated = pcall(function()
		return os.date("%H:%M")
	end)
	if okOs and typeof(dated) == "string" and string.match(dated, "^%d%d:%d%d$") then
		return dated
	end
	return nil
end

task.spawn(function()
	while true do
		local reading = localClock()
		if reading and reading ~= infoText.clock then
			infoText.clock = reading
			composeInfo()
		end
		local okNow, now = pcall(function()
			return os.time()
		end)
		local untilNextMinute = 5
		if okNow and typeof(now) == "number" then
			untilNextMinute = 60 - (now % 60)
		end
		-- wake on the minute, so the number changes when the minute does
		task.wait(math.clamp(untilNextMinute, 1, 60))
	end
end)

----------------------------------------------------------------------
-- update prompt
----------------------------------------------------------------------

-- A number in Ver.txt newer than the one this file carries is the only thing that
-- puts this on screen. Deny silences it for the rest of this session; Update drops
-- this copy and runs the file at CONFIG.updateUrl in its place.
local updateShown = false
local updateDenied = false

local function versionParts(text)
	local parts = {}
	for piece in string.gmatch(text or "", "%d+") do
		table.insert(parts, tonumber(piece) or 0)
	end
	return parts
end

-- the build letter after the number: 1.3b is one build past 1.3, and b is past a,
-- so a lettered file is newer than the bare number it shares
local function versionSuffix(text)
	return string.match(string.lower(tostring(text or "")), "(%a)$") or ""
end

local function isNewer(latest, running)
	local a = versionParts(latest)
	local b = versionParts(running)
	if #a == 0 then
		return false
	end
	for index = 1, math.max(#a, #b) do
		local x = a[index] or 0
		local y = b[index] or 0
		if x > y then
			return true
		elseif x < y then
			return false
		end
	end
	return versionSuffix(latest) > versionSuffix(running)
end

local function applyUpdate()
	-- drop this copy first, so the rerun never stacks a second bar on this one
	if _G.Kbar and typeof(_G.Kbar.destroy) == "function" then
		pcall(_G.Kbar.destroy)
	end
	task.wait(0.1)
	local ok, err = pcall(function()
		local source = fetch(CONFIG.updateUrl)
		if typeof(loadstring) == "function" then
			local chunk = loadstring(source)
			if not chunk then
				error("loadstring returned nothing")
			end
			chunk()
			return
		end
		-- Studio has no loadstring: run the new file as a LocalScript instead
		local holder = Instance.new("LocalScript")
		holder.Name = "KbarUpdate"
		holder.Source = source
		holder.Parent = playerGui
	end)
	if not ok then
		warn("[Kbar] update failed: " .. tostring(err))
	end
end

-- clog.txt is plain text, one thing per line, in four shapes:
--   # <title>    the version the notes belong to
--   [added]      a section: the things that arrived
--   [removed]    a section: the things that went
--   [+] <text>   an entry that arrived    [-] an entry that went    [/] nothing in this section
-- Anything else is skipped, so a line written for a person never shows up in game.
local function parseClog(body)
	local rows = {}
	for line in string.gmatch(body or "", "[^\r\n]+") do
		local trimmed = string.match(line, "^%s*(.-)%s*$") or ""
		if #trimmed > 0 then
			local heading = string.match(trimmed, "^#%s*(.+)$")
			if heading then
				table.insert(rows, { kind = "title", text = heading })
			else
				local section = string.lower(string.match(trimmed, "^%[(%a+)%]$") or "")
				if section == "added" or section == "removed" then
					table.insert(rows, { kind = "section", text = section })
				else
					local mark, rest = string.match(trimmed, "^%[([%+%-/])%]%s*(.*)$")
					if mark and #rest > 0 then
						local kind = mark == "+" and "added" or (mark == "-" and "removed" or "none")
						table.insert(rows, { kind = kind, text = rest })
					end
				end
			end
		end
	end
	return rows
end

local function clogText(row)
	if row.kind == "title" then
		return row.text
	elseif row.kind == "section" then
		return "[" .. row.text .. "]"
	elseif row.kind == "added" then
		return "[+] " .. row.text
	elseif row.kind == "removed" then
		return "[-] " .. row.text
	end
	return "[/] " .. row.text
end

local function clogColour(row)
	if row.kind == "title" then
		return CONFIG.colour.text
	elseif row.kind == "section" then
		return CONFIG.colour.accent
	elseif row.kind == "added" then
		return CONFIG.colour.green
	elseif row.kind == "removed" then
		return CONFIG.colour.red
	end
	return CONFIG.colour.dimmer
end

local function showUpdatePrompt(latest)
	if updateShown or updateDenied then
		return
	end
	updateShown = true

	-- the notes are read here, not on the 60 second poll: a prompt nobody gets to see
	-- is not worth a request
	local clogRows = {}
	pcall(function()
		local body = fetch(CONFIG.clogUrl)
		if typeof(body) == "string" then
			clogRows = parseClog(body)
		end
	end)

	local overlay = make("Frame", {
		Name = "UpdatePrompt",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 40,
	}, gui)
	-- swallow clicks on the shade, so nothing behind the panel can be pressed
	overlay.Active = true

	local PANEL_W = 360
	local PANEL_H = 330

	local panel = panelled(make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		BackgroundColor3 = CONFIG.colour.background,
		ZIndex = 41,
	}), 0)
	corner(panel, 10)
	stroke(panel, CONFIG.colour.edge, CONFIG.strokeThickness, 0.2)
	panel.Parent = overlay

	label(panel, {
		Name = "Title",
		Text = "Update available: " .. tostring(latest),
		Position = UDim2.fromOffset(0, 12),
		Size = UDim2.new(1, 0, 0, 18),
		TextSize = CONFIG.textSize,
		ZIndex = 42,
	})

	label(panel, {
		Name = "Body",
		Text = "An update is available, do you want to update now?",
		Position = UDim2.fromOffset(16, 32),
		Size = UDim2.new(1, -32, 0, 18),
		TextSize = 11,
		TextColor3 = CONFIG.colour.dim,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 42,
	})

	-- the notes: a fixed window with a scrollbar, so a long changelog scrolls inside
	-- the panel rather than growing it off the screen
	local clogHeight = PANEL_H - 58 - 52
	local clogFrame = make("ScrollingFrame", {
		Name = "Clog",
		Position = UDim2.fromOffset(16, 58),
		Size = UDim2.new(1, -32, 0, clogHeight),
		BackgroundColor3 = CONFIG.colour.backgroundTop,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = CONFIG.colour.edge,
		ScrollBarImageTransparency = 0.15,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollingEnabled = true,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ClipsDescendants = true,
		ZIndex = 42,
	}, panel)
	corner(clogFrame, 6)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, clogFrame)
	make("UIListLayout", {
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, clogFrame)

	if #clogRows == 0 then
		clogRows = { { kind = "none", text = "no notes for this version" } }
	end
	for index, row in ipairs(clogRows) do
		label(clogFrame, {
			Name = "Note",
			Text = clogText(row),
			TextSize = 11,
			TextColor3 = clogColour(row),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			-- a long entry wraps onto a second line instead of being cut off: the point
			-- of the notes is that a person can read what changed before they take it
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 16),
			LayoutOrder = index,
			ZIndex = 43,
		})
	end

	local function promptButton(name, text, fill, textColour, offsetX)
		local button = make("TextButton", {
			Name = name,
			Text = text,
			Font = CONFIG.font,
			TextSize = CONFIG.buttonTextSize,
			TextColor3 = textColour,
			AutoButtonColor = false,
			BackgroundColor3 = fill,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, offsetX, 0, PANEL_H - 44),
			Size = UDim2.fromOffset(124, 32),
			ZIndex = 44,
		}, panel)
		corner(button, 7)
		stroke(button, CONFIG.colour.edge, 2, 0.45)
		return button
	end

	local updateButton = promptButton("Update", "Update", CONFIG.colour.buttonFill, CONFIG.colour.background, -66)
	local denyButton = promptButton("Deny", "Deny", CONFIG.colour.red, CONFIG.colour.text, 66)

	track(updateButton.Activated:Connect(function()
		overlay:Destroy()
		task.spawn(applyUpdate)
	end))

	track(denyButton.Activated:Connect(function()
		-- denied: gone for the rest of this game, and not asked again this session
		updateDenied = true
		overlay:Destroy()
	end))
end

local versionFetchWarned = false

local function refreshVersion()
	local ok, body = pcall(function()
		return fetch(CONFIG.verUrl)
	end)
	if ok and typeof(body) == "string" and #body > 0 then
		local tag, version
		for line in string.gmatch(body, "[^\r\n]+") do
			local trimmed = string.match(line, "^%s*(.-)%s*$") or ""
			if #trimmed > 0 then
				if not tag then
					tag = trimmed
				elseif not version then
					version = trimmed
				end
			end
		end
		-- a version is digits, an optional dot, digits, and an optional build letter,
		-- so 1.3b is a version and 1.3 is too. Anything else in that line is noise,
		-- not a number to print, so it is dropped rather than shown.
		if version and not string.match(version, "^%d[%d%.]*%a?$") then
			version = nil
		end
		-- a tag from the file is drawn inside the notch, so it is capped: a long one
		-- would stretch the shut bar past the screen edge
		if tag and #tag > 14 then
			tag = string.sub(tag, 1, 14)
		end
		if tag then
			infoText.tag = tag
		end
		infoText.version = version or CONFIG.versionFallback
		composeInfo()
		if version and isNewer(version, CONFIG.runningVersion) then
			-- the file is ahead of this copy: offer the swap, once
			task.spawn(showUpdatePrompt, version)
		end
		return
	end
	-- no answer: show what this file says it is, not a placeholder, and say so once:
	-- a read that never reached Ver.txt is indistinguishable from "this copy is
	-- current" if it stays silent, which is how a dead update check goes unnoticed
	if not versionFetchWarned then
		versionFetchWarned = true
		warn("[Kbar] could not read Ver.txt: " .. tostring(body))
	end
	infoText.tag = "Indev"
	infoText.version = CONFIG.versionFallback
	composeInfo()
end

task.spawn(function()
	while true do
		refreshVersion()
		task.wait(CONFIG.verRefresh)
	end
end)

----------------------------------------------------------------------
-- chat commands, bound last
----------------------------------------------------------------------

-- The chat hook is the only part of this file that depends on how the executor
-- exposes TextChatService, so it runs after everything else and inside a pcall:
-- a chat that refuses the callback must never take the bar down with it.
local okChat, chatError = pcall(bindCommands)
if not okChat then
	warn("[Kbar] chat commands unavailable: " .. tostring(chatError))
end

----------------------------------------------------------------------
-- public handle
----------------------------------------------------------------------

_G.Kbar = {
	version = CONFIG.runningVersion,
	notify = notify,
	setOpen = setOpen,
	setMenuOpen = setMenuOpen,
	commands = COMMANDS,
	runCommand = runCommand,
	-- ask Ver.txt again right now instead of waiting for the next 60s tick
	checkUpdate = function()
		return refreshVersion()
	end,
	toggleMenu = function()
		setMenuOpen(not menuOpen)
	end,
	toggleFps = function()
		setFpsDisplay(not fpsEnabled)
	end,
	togglePing = function()
		setPingDisplay(not pingEnabled)
	end,
	playerList = setPlayerListOpen,
	togglePlayerList = togglePlayerList,
	serverList = setServerListOpen,
	toggleServerList = handlers.slist,
	destroy = function()
		for _, connection in ipairs(connections) do
			pcall(function()
				connection:Disconnect()
			end)
		end
		connections = {}
		-- give Roblox's own list and health bar back, so unloading leaves the game as
		-- it was found
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
		end)
		if CONFIG.hideDefaultHealth then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, true)
			end)
		end
		if gui.Parent then
			gui:Destroy()
		end
		if notifyGui.Parent then
			notifyGui:Destroy()
		end
	end,
}
