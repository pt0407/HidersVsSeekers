-- MainUIHandler v14 - Hide From The Infected Killer!
-- Security camera lobby: quality POI camera, gloom lighting, cam labels

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local gameEvent = ReplicatedStorage:WaitForChild("GameEvent")
local mapVote = ReplicatedStorage:WaitForChild("MapVote")

local gui = script.Parent

-- === CLEAR OLD UI (fix duplicate UI) ===
for _, child in ipairs(gui:GetChildren()) do
	if child ~= script then
		child:Destroy()
	end
end

-- Colors
local COL_BG_DARK    = Color3.fromRGB(10, 12, 10)
local COL_BG_PANEL   = Color3.fromRGB(22, 26, 22)
local COL_RED        = Color3.fromRGB(170, 25, 25)
local COL_RED_BR     = Color3.fromRGB(210, 35, 35)
local COL_RED_DIM    = Color3.fromRGB(90, 20, 20)
local COL_GREEN      = Color3.fromRGB(30, 80, 40)
local COL_GREEN_BR   = Color3.fromRGB(40, 100, 50)
local COL_TEXT       = Color3.fromRGB(230, 235, 225)
local COL_TEXT_DIM   = Color3.fromRGB(160, 170, 155)
local COL_GOLD       = Color3.fromRGB(210, 180, 60)
local COL_BORDER     = Color3.fromRGB(55, 70, 55)

local FONT_TITLE = Enum.Font.Creepster
local FONT_BODY  = Enum.Font.SourceSans

-- =================================================================
-- BUILD UI
-- =================================================================
local function stroke(frame, color, thick)
	local s = Instance.new("UIStroke")
	s.Color = color or COL_BORDER
	s.Thickness = thick or 1
	s.Parent = frame
	return s
end

local function corner(frame, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 4)
	c.Parent = frame
	return c
end

local function makeBtn(parent, name, text, w, accentColor, layoutOrder)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.new(0, w, 0, 26)
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.TextScaled = true
	btn.BackgroundColor3 = COL_BG_PANEL
	btn.BorderSizePixel = 0
	btn.Font = FONT_BODY
	btn.AutoButtonColor = false
	btn.LayoutOrder = layoutOrder or 1
	corner(btn, 4)
	stroke(btn, accentColor or COL_RED, 1)
	btn.Parent = parent

	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 3, 1, 0)
	stripe.BackgroundColor3 = accentColor or COL_RED
	stripe.BorderSizePixel = 0
	stripe.Parent = btn

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 3)
	pad.PaddingBottom = UDim.new(0, 3)
	pad.Parent = btn

	btn.MouseEnter:Connect(function()
		btn.BackgroundColor3 = COL_BG_DARK
		stripe.BackgroundColor3 = COL_RED_BR
	end)
	btn.MouseLeave:Connect(function()
		btn.BackgroundColor3 = COL_BG_PANEL
		stripe.BackgroundColor3 = accentColor or COL_RED
	end)
	return btn
end

-- Background
local background = Instance.new("Frame")
background.Name = "Background"
background.Size = UDim2.new(1, 0, 1, 0)
background.BackgroundColor3 = COL_BG_DARK
background.BackgroundTransparency = 0
background.BorderSizePixel = 0
background.ZIndex = 0
background.Parent = gui

local bgGradient = Instance.new("UIGradient")
bgGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 24, 20)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(10, 12, 10)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(6, 7, 6)),
})
bgGradient.Rotation = 90
bgGradient.Parent = background

-- Subtle red glow at top
local topGlow = Instance.new("Frame")
topGlow.Name = "TopGlow"
topGlow.Size = UDim2.new(1, 0, 0, 160)
topGlow.Position = UDim2.new(0, 0, 0, 0)
topGlow.BackgroundColor3 = COL_RED
topGlow.BackgroundTransparency = 0.92
topGlow.BorderSizePixel = 0
topGlow.ZIndex = 1
topGlow.Parent = background

local glowGrad = Instance.new("UIGradient")
glowGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(170, 25, 25)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 25, 25)),
})
glowGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.6),
	NumberSequenceKeypoint.new(1, 1),
})
glowGrad.Rotation = 90
glowGrad.Parent = topGlow

-- Top bar
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 36)
topBar.BackgroundColor3 = COL_BG_DARK
topBar.BackgroundTransparency = 0.1
--topBar.BorderSizePixel = 0
topBar.ZIndex = 5
topBar.Parent = gui

local topAccent = Instance.new("Frame")
topAccent.Size = UDim2.new(1, 0, 0, 2)
topAccent.Position = UDim2.new(0, 0, 1, -2)
topAccent.BackgroundColor3 = COL_RED
--topAccent.BorderSizePixel = 0
topAccent.ZIndex = 6
topAccent.Parent = topBar

-- Coins
local coinsFrame = Instance.new("Frame")
coinsFrame.Name = "CoinsFrame"
coinsFrame.AnchorPoint = Vector2.new(0, 0.5)
coinsFrame.Size = UDim2.new(0, 120, 0, 26)
coinsFrame.Position = UDim2.new(0, 10, 0.5, 0)
coinsFrame.BackgroundColor3 = COL_BG_PANEL
coinsFrame.BackgroundTransparency = 0.1
--coinsFrame.BorderSizePixel = 0
coinsFrame.ZIndex = 7
corner(coinsFrame, 4)
stroke(coinsFrame, COL_GREEN, 1)
coinsFrame.Parent = topBar

local coinsIcon = Instance.new("ImageLabel")
coinsIcon.Size = UDim2.new(0, 18, 0, 18)
coinsIcon.Position = UDim2.new(0, 6, 0.5, -9)
coinsIcon.BackgroundTransparency = 1
coinsIcon.Image = "rbxassetid://10734949976"
coinsIcon.ZIndex = 8
coinsIcon.Parent = coinsFrame

local coinsLabel = Instance.new("TextLabel")
coinsLabel.Name = "CoinsLabel"
coinsLabel.Size = UDim2.new(1, -30, 1, 0)
coinsLabel.Position = UDim2.new(0, 30, 0, 0)
coinsLabel.Text = "0"
coinsLabel.TextColor3 = COL_GOLD
coinsLabel.BackgroundTransparency = 1
coinsLabel.TextScaled = true
coinsLabel.Font = FONT_BODY
coinsLabel.TextXAlignment = Enum.TextXAlignment.Left
coinsLabel.ZIndex = 8
coinsLabel.Parent = coinsFrame

-- Top right buttons
local premiumShopBtn = makeBtn(topBar, "PremiumShopBtn", "PREMIUM", 110, COL_RED, 1)
premiumShopBtn.AnchorPoint = Vector2.new(1, 0.5)
premiumShopBtn.Position = UDim2.new(1, -10, 0.5, 0)
premiumShopBtn.ZIndex = 7

local notesBtn = makeBtn(topBar, "NotesBtn", "NOTES", 90, COL_GREEN, 2)
notesBtn.AnchorPoint = Vector2.new(1, 0.5)
notesBtn.Position = UDim2.new(1, -130, 0.5, 0)
notesBtn.ZIndex = 7

-- Bottom bar
local bottomBar = Instance.new("Frame")
bottomBar.Name = "BottomBar"
bottomBar.Size = UDim2.new(1, 0, 0, 36)
bottomBar.Position = UDim2.new(0, 0, 1, -36)
bottomBar.BackgroundColor3 = COL_BG_DARK
bottomBar.BackgroundTransparency = 0.1
--bottomBar.BorderSizePixel = 0
bottomBar.ZIndex = 5
bottomBar.Parent = gui

local bottomAccent = Instance.new("Frame")
bottomAccent.Size = UDim2.new(1, 0, 0, 2)
bottomAccent.Position = UDim2.new(0, 0, 0, 0)
bottomAccent.BackgroundColor3 = COL_GREEN
--bottomAccent.BorderSizePixel = 0
bottomAccent.ZIndex = 6
bottomAccent.Parent = bottomBar

local bottomContainer = Instance.new("Frame")
bottomContainer.Name = "BtnContainer"
bottomContainer.AnchorPoint = Vector2.new(0.5, 0.5)
bottomContainer.Size = UDim2.new(0, 260, 0, 26)
bottomContainer.Position = UDim2.new(0.5, 0, 0.5, 0)
bottomContainer.BackgroundTransparency = 1
bottomContainer.ZIndex = 7
bottomContainer.Parent = bottomBar

local bottomLayout = Instance.new("UIListLayout")
bottomLayout.FillDirection = Enum.FillDirection.Horizontal
bottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
bottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
bottomLayout.Padding = UDim.new(0, 12)
bottomLayout.Parent = bottomContainer

local shopBtn = makeBtn(bottomContainer, "ShopBtn", "SHOP", 120, COL_RED, 1)
local mapsBtn = makeBtn(bottomContainer, "MapsBtn", "MAPS", 120, COL_GREEN, 2)

-- Title area with backdrop
local titleBackdrop = Instance.new("Frame")
titleBackdrop.Name = "TitleBackdrop"
titleBackdrop.AnchorPoint = Vector2.new(0.5, 0)
titleBackdrop.Size = UDim2.new(0, 650, 0, 100)
titleBackdrop.Position = UDim2.new(0.5, 0, 0, 50)
titleBackdrop.BackgroundColor3 = COL_BG_DARK
titleBackdrop.BackgroundTransparency = 0.25
--titleBackdrop.BorderSizePixel = 0
titleBackdrop.ZIndex = 10
corner(titleBackdrop, 8)
stroke(titleBackdrop, COL_RED_DIM, 1)
titleBackdrop.Parent = gui

local titleAccent = Instance.new("Frame")
titleAccent.Size = UDim2.new(1, 0, 0, 3)
titleAccent.Position = UDim2.new(0, 0, 0, 0)
titleAccent.BackgroundColor3 = COL_RED
--titleAccent.BorderSizePixel = 0
titleAccent.ZIndex = 11
titleAccent.Parent = titleBackdrop

local gameTitle = Instance.new("TextLabel")
gameTitle.Name = "GameTitle"
gameTitle.AnchorPoint = Vector2.new(0.5, 0.5)
gameTitle.Size = UDim2.new(0, 580, 0, 55)
gameTitle.Position = UDim2.new(0.5, 0, 0, 42)
gameTitle.Text = "Hide From The Infected Killer!"
gameTitle.TextColor3 = COL_RED_BR
gameTitle.BackgroundTransparency = 1
gameTitle.TextScaled = true
gameTitle.Font = FONT_TITLE
gameTitle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
gameTitle.TextStrokeTransparency = 0.5
gameTitle.ZIndex = 12
gameTitle.Parent = gui

local statusText = Instance.new("TextLabel")
statusText.Name = "StatusText"
statusText.AnchorPoint = Vector2.new(0.5, 0.5)
statusText.Size = UDim2.new(0, 400, 0, 22)
statusText.Position = UDim2.new(0.5, 0, 0, 80)
statusText.Text = "Waiting for players..."
statusText.TextColor3 = COL_TEXT_DIM
statusText.BackgroundTransparency = 1
statusText.TextScaled = true
statusText.Font = FONT_BODY
statusText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
statusText.TextStrokeTransparency = 0.6
statusText.ZIndex = 12
statusText.Parent = gui

local playerCountLabel = Instance.new("TextLabel")
playerCountLabel.Name = "PlayerCount"
playerCountLabel.AnchorPoint = Vector2.new(0.5, 0.5)
playerCountLabel.Size = UDim2.new(0, 200, 0, 20)
playerCountLabel.Position = UDim2.new(0.5, 0, 0, 100)
playerCountLabel.Text = "Players: 0"
playerCountLabel.TextColor3 = COL_TEXT
playerCountLabel.BackgroundTransparency = 1
playerCountLabel.TextScaled = true
playerCountLabel.Font = FONT_BODY
playerCountLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
playerCountLabel.TextStrokeTransparency = 0.6
playerCountLabel.ZIndex = 12
playerCountLabel.Parent = gui

-- Framed map preview in center (BIG - takes majority of screen)
local vpContainer = Instance.new("Frame")
vpContainer.Name = "VPContainer"
vpContainer.AnchorPoint = Vector2.new(0.5, 0.5)
vpContainer.Size = UDim2.new(0.88, 0, 0.62, 0)
vpContainer.Position = UDim2.new(0.5, 0, 0.5, 35)
vpContainer.BackgroundColor3 = COL_BG_DARK
vpContainer.BackgroundTransparency = 0.2
--vpContainer.BorderSizePixel = 0
vpContainer.ZIndex = 10
corner(vpContainer, 10)
stroke(vpContainer, COL_RED, 2)
vpContainer.Parent = gui

local vpTitle = Instance.new("TextLabel")
vpTitle.Name = "VPTitle"
vpTitle.Size = UDim2.new(1, -30, 0, 22)
vpTitle.Position = UDim2.new(0, 15, 0, 6)
vpTitle.Text = "CAM-01  //  ABANDONED CAMP"
vpTitle.TextColor3 = COL_RED_BR
vpTitle.BackgroundTransparency = 1
vpTitle.TextScaled = true
vpTitle.Font = FONT_TITLE
vpTitle.TextXAlignment = Enum.TextXAlignment.Left
vpTitle.ZIndex = 13
vpTitle.Parent = vpContainer

-- Blinking recording dot
local recDot = Instance.new("Frame")
recDot.Name = "RecDot"
recDot.Size = UDim2.new(0, 8, 0, 8)
recDot.Position = UDim2.new(1, -16, 0, 7)
recDot.BackgroundColor3 = COL_RED_BR
recDot.BorderSizePixel = 0
recDot.ZIndex = 14
recDot.Parent = vpTitle
corner(recDot, 4)

task.spawn(function()
	while true do
		recDot.BackgroundTransparency = 0.2
		task.wait(0.5)
		recDot.BackgroundTransparency = 1
		task.wait(0.5)
	end
end)

local viewport = Instance.new("ViewportFrame")
viewport.Name = "MapViewport"
viewport.Size = UDim2.new(1, -20, 1, -40)
viewport.Position = UDim2.new(0, 10, 0, 32)
viewport.BackgroundColor3 = Color3.fromRGB(8, 10, 8)
viewport.BackgroundTransparency = 0
viewport.BorderSizePixel = 0
viewport.ZIndex = 11
viewport.Parent = vpContainer

-- === VIEWPORT LIGHTING (gloomy horror atmosphere) ===
viewport.Ambient = Color3.fromRGB(25, 28, 35)
viewport.LightColor = Color3.fromRGB(80, 85, 100)
viewport.LightDirection = Vector3.new(-1, -0.5, -0.3)

local vpCamera = Instance.new("Camera")
vpCamera.CFrame = CFrame.new(Vector3.new(200, 600, 300), Vector3.new(31, 501, 200))
vpCamera.Parent = viewport
viewport.CurrentCamera = vpCamera

-- === GLOOM OVERLAYS ===
-- Dark vignette (stronger for security monitor feel)
local vignette = Instance.new("ImageLabel")
vignette.Name = "Vignette"
vignette.Size = UDim2.new(1, 0, 1, 0)
vignette.BackgroundTransparency = 1
vignette.Image = "rbxassetid://4635150944"
vignette.ImageTransparency = 0.6
vignette.ScaleType = Enum.ScaleType.Stretch
vignette.ZIndex = 12
vignette.Parent = viewport

-- Gloom gradient (dark blue-green tint from top, simulating night fog)
local gloomGradient = Instance.new("Frame")
gloomGradient.Name = "GloomGradient"
gloomGradient.Size = UDim2.new(1, 0, 1, 0)
gloomGradient.BackgroundColor3 = Color3.fromRGB(15, 20, 30)
gloomGradient.BackgroundTransparency = 0.1
gloomGradient.BorderSizePixel = 0
gloomGradient.ZIndex = 12
gloomGradient.Parent = viewport

local gloomGrad = Instance.new("UIGradient")
gloomGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 15, 25)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 25, 35)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 8, 15)),
})
gloomGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.3),
	NumberSequenceKeypoint.new(0.5, 0.7),
	NumberSequenceKeypoint.new(1, 0.2),
})
gloomGrad.Rotation = 90
gloomGrad.Parent = gloomGradient

-- === SECURITY CAMERA EFFECTS ===
-- 1. Scanlines (visible horizontal lines)
local scanlines = Instance.new("ImageLabel")
scanlines.Name = "Scanlines"
scanlines.Size = UDim2.new(1, 0, 1, 0)
scanlines.BackgroundTransparency = 1
scanlines.Image = "rbxassetid://4635106144"
scanlines.ImageTransparency = 0.7
scanlines.ScaleType = Enum.ScaleType.Tile
scanlines.TileSize = UDim2.new(0, 1, 0, 3)
scanlines.ZIndex = 14
scanlines.Parent = viewport

-- 2. TV graining/static noise (animated)
local staticNoise = Instance.new("ImageLabel")
staticNoise.Name = "StaticNoise"
staticNoise.Size = UDim2.new(1, 0, 1, 0)
staticNoise.BackgroundTransparency = 1
staticNoise.Image = "rbxassetid://4635150944"
staticNoise.ImageColor3 = Color3.fromRGB(200, 210, 220)
staticNoise.ImageTransparency = 0.85
staticNoise.ScaleType = Enum.ScaleType.Tile
staticNoise.TileSize = UDim2.new(0, 128, 0, 128)
staticNoise.ZIndex = 15
staticNoise.Parent = viewport

task.spawn(function()
	while true do
		staticNoise.TileSize = UDim2.new(0, math.random(64, 200), 0, math.random(64, 200))
		staticNoise.ImageTransparency = 0.82 + math.random() * 0.08
		task.wait(0.06)
	end
end)

-- 3. CCTV green tint (night vision feel)
local cctvTint = Instance.new("Frame")
cctvTint.Name = "CCTVTint"
cctvTint.Size = UDim2.new(1, 0, 1, 0)
cctvTint.BackgroundColor3 = Color3.fromRGB(40, 80, 60)
cctvTint.BackgroundTransparency = 0.88
cctvTint.BorderSizePixel = 0
cctvTint.ZIndex = 13
cctvTint.Parent = viewport

-- 4. Timecode display (bottom right of viewport)
local timecode = Instance.new("TextLabel")
timecode.Name = "Timecode"
timecode.Size = UDim2.new(0, 180, 0, 18)
timecode.Position = UDim2.new(1, -185, 1, -22)
timecode.BackgroundTransparency = 1
timecode.Text = "REC 00:00:00"
timecode.TextColor3 = COL_RED_BR
timecode.TextScaled = true
timecode.Font = Enum.Font.Code
timecode.TextXAlignment = Enum.TextXAlignment.Right
timecode.ZIndex = 16
timecode.Parent = viewport

task.spawn(function()
	local start = tick()
	while true do
		local elapsed = math.floor(tick() - start)
		local h = math.floor(elapsed / 3600)
		local m = math.floor((elapsed % 3600) / 60)
		local s = elapsed % 60
		timecode.Text = string.format("REC %02d:%02d:%02d", h, m, s)
		task.wait(0.5)
	end
end)

-- 5. Camera label (top left, changes with viewpoint)
local camLabel = Instance.new("TextLabel")
camLabel.Name = "CamLabel"
camLabel.Size = UDim2.new(0, 200, 0, 18)
camLabel.Position = UDim2.new(0, 10, 0, 4)
camLabel.BackgroundTransparency = 1
camLabel.Text = "CAM-01"
camLabel.TextColor3 = COL_TEXT_DIM
camLabel.TextScaled = true
camLabel.Font = Enum.Font.Code
camLabel.TextXAlignment = Enum.TextXAlignment.Left
camLabel.ZIndex = 16
camLabel.Parent = viewport

-- Voting panel
local votingPanel = Instance.new("Frame")
votingPanel.Name = "VotingPanel"
votingPanel.AnchorPoint = Vector2.new(0.5, 0.5)
votingPanel.Size = UDim2.new(0, 420, 0, 280)
votingPanel.Position = UDim2.new(0.5, 0, 0.5, 35)
votingPanel.BackgroundColor3 = COL_BG_DARK
votingPanel.BackgroundTransparency = 0.05
votingPanel.Visible = false
votingPanel.ZIndex = 20
corner(votingPanel, 6)
stroke(votingPanel, COL_RED, 2)
votingPanel.Parent = gui

local votingTitle = Instance.new("TextLabel")
votingTitle.Name = "VotingTitle"
votingTitle.Size = UDim2.new(1, 0, 0, 35)
votingTitle.Position = UDim2.new(0, 0, 0, 10)
votingTitle.Text = "VOTE FOR NEXT MAP"
votingTitle.TextColor3 = COL_RED_BR
votingTitle.BackgroundTransparency = 1
votingTitle.TextScaled = true
votingTitle.Font = FONT_TITLE
votingTitle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
votingTitle.TextStrokeTransparency = 0.5
votingTitle.ZIndex = 21
votingTitle.Parent = votingPanel

local votingTimer = Instance.new("TextLabel")
votingTimer.Name = "VotingTimer"
votingTimer.Size = UDim2.new(1, 0, 0, 20)
votingTimer.Position = UDim2.new(0, 0, 0, 48)
votingTimer.Text = ""
votingTimer.TextColor3 = COL_GOLD
votingTimer.BackgroundTransparency = 1
votingTimer.TextScaled = true
votingTimer.Font = FONT_BODY
votingTimer.ZIndex = 21
votingTimer.Parent = votingPanel

local votingOptions = Instance.new("Frame")
votingOptions.Name = "VotingOptions"
votingOptions.Size = UDim2.new(1, -20, 0, 160)
votingOptions.Position = UDim2.new(0, 10, 0, 75)
votingOptions.BackgroundTransparency = 1
votingOptions.ZIndex = 21
votingOptions.Parent = votingPanel

local votingLayout = Instance.new("UIListLayout")
votingLayout.Padding = UDim.new(0, 6)
votingLayout.Parent = votingOptions

for i = 1, 4 do
	local opt = Instance.new("Frame")
	opt.Name = "Option" .. i
	opt.Size = UDim2.new(1, 0, 0, 34)
	opt.BackgroundColor3 = COL_BG_PANEL
	opt.BackgroundTransparency = 0.1
	opt.ZIndex = 21
	corner(opt, 3)
	stroke(opt, COL_BORDER, 1)
	opt.Parent = votingOptions

	local btn = Instance.new("TextButton")
	btn.Name = "Button"
	btn.Size = UDim2.new(1, -45, 1, 0)
	btn.Text = "Option " .. i
	btn.TextColor3 = COL_TEXT
	btn.TextScaled = true
	btn.BackgroundColor3 = COL_BG_PANEL
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.Font = FONT_BODY
	btn.AutoButtonColor = false
	btn.ZIndex = 22
	btn.Parent = opt

	local vc = Instance.new("TextLabel")
	vc.Name = "VoteCount"
	vc.Size = UDim2.new(0, 40, 1, 0)
	vc.Position = UDim2.new(1, -42, 0, 0)
	vc.Text = "0"
	vc.TextColor3 = COL_GOLD
	vc.BackgroundTransparency = 1
	vc.TextScaled = true
	vc.Font = FONT_TITLE
	vc.ZIndex = 22
	vc.Parent = opt
end

local votingResult = Instance.new("TextLabel")
votingResult.Name = "VotingResult"
votingResult.Size = UDim2.new(1, 0, 0, 25)
votingResult.Position = UDim2.new(0, 0, 1, -30)
votingResult.Text = ""
votingResult.TextColor3 = COL_GREEN_BR
votingResult.BackgroundTransparency = 1
votingResult.TextScaled = true
votingResult.Font = FONT_TITLE
votingResult.Visible = false
votingResult.ZIndex = 21
votingResult.Parent = votingPanel

-- Map selected overlay
local selectedOverlay = Instance.new("Frame")
selectedOverlay.Name = "SelectedOverlay"
selectedOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
selectedOverlay.Size = UDim2.new(0, 400, 0, 80)
selectedOverlay.Position = UDim2.new(0.5, 0, 0.5, 35)
selectedOverlay.BackgroundColor3 = COL_BG_DARK
selectedOverlay.BackgroundTransparency = 0.05
selectedOverlay.Visible = false
selectedOverlay.ZIndex = 20
corner(selectedOverlay, 6)
stroke(selectedOverlay, COL_GREEN, 2)
selectedOverlay.Parent = gui

local selectedText = Instance.new("TextLabel")
selectedText.Name = "SelectedText"
selectedText.Size = UDim2.new(1, -20, 0, 35)
selectedText.Position = UDim2.new(0, 10, 0, 10)
selectedText.Text = ""
selectedText.TextColor3 = COL_GREEN_BR
selectedText.BackgroundTransparency = 1
selectedText.TextScaled = true
selectedText.Font = FONT_TITLE
selectedText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
selectedText.TextStrokeTransparency = 0.5
selectedText.ZIndex = 21
selectedText.Parent = selectedOverlay

local loadingBarBg = Instance.new("Frame")
loadingBarBg.Name = "LoadingBarBg"
loadingBarBg.AnchorPoint = Vector2.new(0.5, 0)
loadingBarBg.Size = UDim2.new(0.8, 0, 0, 8)
loadingBarBg.Position = UDim2.new(0.5, 0, 0, 55)
loadingBarBg.BackgroundColor3 = COL_BG_PANEL
--loadingBarBg.BorderSizePixel = 0
loadingBarBg.ZIndex = 21
corner(loadingBarBg, 3)
loadingBarBg.Parent = selectedOverlay

local loadingBar = Instance.new("Frame")
loadingBar.Name = "LoadingBar"
loadingBar.Size = UDim2.new(0, 0, 1, 0)
loadingBar.BackgroundColor3 = COL_GREEN_BR
--loadingBar.BorderSizePixel = 0
loadingBar.ZIndex = 22
corner(loadingBar, 3)
loadingBar.Parent = loadingBarBg

-- In-game timer
local timerLabel = Instance.new("TextLabel")
timerLabel.Name = "TimerLabel"
timerLabel.AnchorPoint = Vector2.new(0.5, 0)
timerLabel.Size = UDim2.new(0, 160, 0, 32)
timerLabel.Position = UDim2.new(0.5, 0, 0, 44)
timerLabel.Text = ""
timerLabel.TextColor3 = COL_TEXT
timerLabel.BackgroundTransparency = 0.1
timerLabel.BackgroundColor3 = COL_BG_DARK
timerLabel.TextScaled = true
timerLabel.Font = FONT_TITLE
--timerLabel.Visible = false
timerLabel.ZIndex = 15
corner(timerLabel, 4)
stroke(timerLabel, COL_RED, 1)
timerLabel.Parent = gui

-- Announcement
local announceFrame = Instance.new("Frame")
announceFrame.Name = "AnnounceFrame"
announceFrame.AnchorPoint = Vector2.new(0.5, 0.5)
announceFrame.Size = UDim2.new(0, 500, 0, 55)
announceFrame.Position = UDim2.new(0.5, 0, 0.3, 0)
announceFrame.BackgroundTransparency = 1
announceFrame.Visible = false
announceFrame.ZIndex = 15
announceFrame.Parent = gui

local announceText = Instance.new("TextLabel")
announceText.Name = "AnnounceText"
announceText.Size = UDim2.new(1, 0, 1, 0)
announceText.Text = ""
announceText.TextColor3 = COL_RED_BR
announceText.BackgroundTransparency = 1
announceText.TextScaled = true
announceText.Font = FONT_TITLE
announceText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
announceText.TextStrokeTransparency = 0.5
announceText.ZIndex = 16
announceText.Parent = announceFrame

-- Notification
local notifLabel = Instance.new("TextLabel")
notifLabel.Name = "NotifLabel"
notifLabel.AnchorPoint = Vector2.new(0.5, 1)
notifLabel.Size = UDim2.new(0, 350, 0, 24)
notifLabel.Position = UDim2.new(0.5, 0, 1, -44)
notifLabel.Text = ""
notifLabel.TextColor3 = COL_TEXT
notifLabel.BackgroundTransparency = 0.1
notifLabel.BackgroundColor3 = COL_BG_DARK
notifLabel.TextScaled = true
notifLabel.Font = FONT_BODY
notifLabel.Visible = false
notifLabel.ZIndex = 15
corner(notifLabel, 3)
stroke(notifLabel, COL_GREEN, 1)
notifLabel.Parent = gui

-- Infection overlay
local infectionOverlay = Instance.new("Frame")
infectionOverlay.Name = "InfectionOverlay"
infectionOverlay.Size = UDim2.new(1, 0, 1, 0)
infectionOverlay.BackgroundColor3 = COL_RED
infectionOverlay.BackgroundTransparency = 1
infectionOverlay.Visible = false
infectionOverlay.ZIndex = 20
infectionOverlay.Parent = gui

local infectionText = Instance.new("TextLabel")
infectionText.Name = "InfectionText"
infectionText.AnchorPoint = Vector2.new(0.5, 0)
infectionText.Size = UDim2.new(0, 350, 0, 45)
infectionText.Position = UDim2.new(0.5, 0, 0.25, 0)
infectionText.Text = "INFECTION IN PROGRESS..."
infectionText.TextColor3 = COL_TEXT
infectionText.BackgroundTransparency = 1
infectionText.TextScaled = true
infectionText.Font = FONT_TITLE
infectionText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
infectionText.TextStrokeTransparency = 0.5
infectionText.ZIndex = 21
infectionText.Parent = infectionOverlay

local infectionProgress = Instance.new("Frame")
infectionProgress.Name = "InfectionProgress"
infectionProgress.AnchorPoint = Vector2.new(0.5, 0)
infectionProgress.Size = UDim2.new(0, 250, 0, 14)
infectionProgress.Position = UDim2.new(0.5, 0, 0.25, 55)
infectionProgress.BackgroundColor3 = COL_BG_DARK
infectionProgress.ZIndex = 21
corner(infectionProgress, 3)
stroke(infectionProgress, COL_RED, 1)
infectionProgress.Parent = infectionOverlay

local infectionBar = Instance.new("Frame")
infectionBar.Name = "InfectionBar"
infectionBar.Size = UDim2.new(0, 0, 1, 0)
infectionBar.BackgroundColor3 = COL_RED_BR
--infectionBar.BorderSizePixel = 0
infectionBar.ZIndex = 22
corner(infectionBar, 3)
infectionBar.Parent = infectionProgress

-- Cinematic label
local cinematicLabel = Instance.new("TextLabel")
cinematicLabel.Name = "CinematicLabel"
cinematicLabel.AnchorPoint = Vector2.new(0.5, 1)
cinematicLabel.Size = UDim2.new(0, 400, 0, 40)
cinematicLabel.Position = UDim2.new(0.5, 0, 0.85, 0)
cinematicLabel.Text = ""
cinematicLabel.TextColor3 = COL_RED_BR
cinematicLabel.BackgroundTransparency = 1
cinematicLabel.TextScaled = true
cinematicLabel.Font = FONT_TITLE
cinematicLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
cinematicLabel.TextStrokeTransparency = 0.5
cinematicLabel.Visible = false
cinematicLabel.ZIndex = 15
cinematicLabel.Parent = gui

-- =================================================================
-- STATE & ACS HUD MANAGEMENT
-- =================================================================
local inLobby = true
local ACS_GUI_NAMES = {"StatusUI", "CombatLog", "GPShud"}
local playerGui = player:WaitForChild("PlayerGui")

local function suppressACSHUD(child)
	if not child then return end
	if child:IsA("ScreenGui") then
		for _, name in ipairs(ACS_GUI_NAMES) do
			if child.Name == name then
				if inLobby then
					child.Enabled = false
				end
				return
			end
		end
	end
end

for _, child in ipairs(playerGui:GetChildren()) do
	suppressACSHUD(child)
end
playerGui.ChildAdded:Connect(suppressACSHUD)

task.spawn(function()
	while true do
		task.wait(0.5)
		for _, name in ipairs(ACS_GUI_NAMES) do
			local sg = playerGui:FindFirstChild(name)
			if sg and sg:IsA("ScreenGui") then
				if inLobby and sg.Enabled then
					sg.Enabled = false
				elseif not inLobby and not sg.Enabled then
					sg.Enabled = true
				end
			end
		end
	end
end)

local function hideACSHUDs()
	for _, name in ipairs(ACS_GUI_NAMES) do
		local sg = playerGui:FindFirstChild(name)
		if sg and sg:IsA("ScreenGui") then sg.Enabled = false end
	end
end

local function showACSHUDs()
	for _, name in ipairs(ACS_GUI_NAMES) do
		local sg = playerGui:FindFirstChild(name)
		if sg and sg:IsA("ScreenGui") then sg.Enabled = true end
	end
end

-- =================================================================
-- VIEWPORT MAP SHOWCASE
-- =================================================================
local viewportModel = nil
local showcaseActive = false
local showcaseThread = nil

-- 5 quality viewpoints - INSIDE the tree perimeter, no trees between camera and landmark
-- Tree rows: North z=-110, South z=510, West x=-330. Cameras stay inside (between rows).
local viewpoints = {
	-- 1. Watchtower @ 120,548,130 - camera south of it (inside map), looking north
	{pos = Vector3.new(120, 620, 200), look = Vector3.new(120, 548, 130), label = "CAM-01 // WATCHTOWER"},
	-- 2. Command tent @ 31,507,120 - camera directly above, looking down at angle
	{pos = Vector3.new(31, 600, 50), look = Vector3.new(31, 507, 120), label = "CAM-02 // COMMAND TENT"},
	-- 3. South camp @ -55,503,410 - camera north of it (inside map), looking south
	{pos = Vector3.new(-55, 600, 330), look = Vector3.new(-55, 503, 410), label = "CAM-03 // SOUTH CAMP"},
	-- 4. West tent @ -220,507,200 - camera east of it (inside map), looking west
	{pos = Vector3.new(-130, 600, 200), look = Vector3.new(-220, 507, 200), label = "CAM-04 // WEST PERIMETER"},
	-- 5. East bonfire @ 200,503,220 - camera west of it (inside map), looking east
	{pos = Vector3.new(120, 600, 220), look = Vector3.new(200, 503, 220), label = "CAM-05 // EAST BONFIRE"},
}

local function loadMapIntoViewport()
	if viewportModel then viewportModel:Destroy() end
	local mapPreview = ReplicatedStorage:WaitForChild("MapPreview", 30)
	if not mapPreview then
		warn("[MainUI] MapPreview not found")
		return false
	end
	viewportModel = mapPreview:Clone()
	viewportModel.Parent = viewport
	print("[MainUI] Loaded map into viewport: " .. #viewportModel:GetChildren() .. " children")
	return true
end

local function startShowcase()
	if showcaseActive then return end
	showcaseActive = true

	if not viewportModel then
		local ok = loadMapIntoViewport()
		if not ok then
			showcaseActive = false
			return
		end
	end

	showcaseThread = task.spawn(function()
		local currentIndex = 1
		local holdTime = 5      -- seconds to hold at each viewpoint
		local transitionTime = 3  -- seconds to smoothly move A to B

		local currentPos = viewpoints[1].pos
		local currentLook = viewpoints[1].look
		vpCamera.CFrame = CFrame.new(currentPos, currentLook)
		camLabel.Text = viewpoints[1].label

		while showcaseActive do
			-- Hold at current viewpoint (NO shake, just still)
			local holdStart = tick()
			while tick() - holdStart < holdTime and showcaseActive do
				task.wait(0.1)
			end

			if not showcaseActive then break end

			-- Smoothly move to next viewpoint (A to B)
			currentIndex = currentIndex % #viewpoints + 1
			local nextVp = viewpoints[currentIndex]
			local targetPos = nextVp.pos
			local targetLook = nextVp.look

			-- Manual interpolation (smooth A to B, no shaking)
			local transStart = tick()
			local startPos = currentPos
			local startLook = currentLook
			while tick() - transStart < transitionTime and showcaseActive do
				local t = (tick() - transStart) / transitionTime
				local smoothT = 0.5 - 0.5 * math.cos(t * math.pi)  -- ease in-out sine
				local pos = startPos:Lerp(targetPos, smoothT)
				local look = startLook:Lerp(targetLook, smoothT)
				vpCamera.CFrame = CFrame.new(pos, look)
				task.wait(0.03)
			end

			if not showcaseActive then break end
			currentPos = targetPos
			currentLook = targetLook
			camLabel.Text = viewpoints[currentIndex].label
		end
	end)
end

local function stopShowcase()
	showcaseActive = false
	if showcaseThread then
		task.cancel(showcaseThread)
		showcaseThread = nil
	end
end

-- =================================================================
-- STATE MANAGEMENT
-- =================================================================
local function showLobby()
	inLobby = true
	background.Visible = true
	topBar.Visible = true
	bottomBar.Visible = true
	titleBackdrop.Visible = true
	gameTitle.Visible = true
	statusText.Visible = true
	playerCountLabel.Visible = true
	vpContainer.Visible = true
	votingPanel.Visible = false
	selectedOverlay.Visible = false
	timerLabel.Visible = false
	hideACSHUDs()
	startShowcase()
end

local function hideLobby()
	inLobby = false
	background.Visible = false
	topBar.Visible = false
	bottomBar.Visible = false
	titleBackdrop.Visible = false
	gameTitle.Visible = false
	statusText.Visible = false
	playerCountLabel.Visible = false
	vpContainer.Visible = false
	votingPanel.Visible = false
	selectedOverlay.Visible = false
	stopShowcase()
	showACSHUDs()
end

local function showVoting()
	inLobby = true
	background.Visible = true
	topBar.Visible = true
	bottomBar.Visible = true
	titleBackdrop.Visible = false
	gameTitle.Visible = false
	statusText.Visible = false
	playerCountLabel.Visible = false
	vpContainer.Visible = true
	votingPanel.Visible = true
	selectedOverlay.Visible = false
	timerLabel.Visible = false
	hideACSHUDs()
	startShowcase()
end

local function showSelected(mapName)
	votingPanel.Visible = false
	selectedOverlay.Visible = true
	selectedText.Text = mapName .. " selected!"
	loadingBar.Size = UDim2.new(0, 0, 1, 0)
	local tween = TweenService:Create(loadingBar, TweenInfo.new(2, Enum.EasingStyle.Linear), {Size = UDim2.new(1, 0, 1, 0)})
	tween:Play()
end

-- =================================================================
-- PLAYER COUNT
-- =================================================================
local function updatePlayerCount()
	playerCountLabel.Text = "Players: " .. #Players:GetPlayers()
end
Players.PlayerAdded:Connect(updatePlayerCount)
Players.PlayerRemoving:Connect(updatePlayerCount)
updatePlayerCount()

-- =================================================================
-- NOTIFICATION
-- =================================================================
local notifHideTask = nil
local function showNotification(text)
	notifLabel.Text = text
	notifLabel.Visible = true
	notifLabel.TextTransparency = 0
	notifLabel.BackgroundTransparency = 0.1
	if notifHideTask then task.cancel(notifHideTask) end
	notifHideTask = task.delay(4, function()
		local tween = TweenService:Create(notifLabel, TweenInfo.new(0.5), {TextTransparency = 1, BackgroundTransparency = 1})
		tween:Play()
		tween.Completed:Connect(function() notifLabel.Visible = false end)
	end)
end

-- =================================================================
-- ANNOUNCEMENT
-- =================================================================
local function showAnnouncement(text)
	announceText.Text = text
	announceFrame.Visible = true
	announceText.TextTransparency = 1
	local t1 = TweenService:Create(announceText, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {TextTransparency = 0})
	t1:Play()
	task.wait(4)
	local t3 = TweenService:Create(announceText, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {TextTransparency = 1})
	t3:Play()
	t3.Completed:Connect(function() announceFrame.Visible = false end)
end

-- =================================================================
-- CINEMATIC CAMERA
-- =================================================================
local cinematicActive = false
local function startCinematic(mapName)
	cinematicActive = true
	cinematicLabel.Visible = true
	cinematicLabel.Text = mapName
	hideLobby()
	task.wait(0.5)

	local map = Workspace:FindFirstChild("Abandoned Camp Map")
	if not map then
		cinematicActive = false
		cinematicLabel.Visible = false
		return
	end

	local waypoints = {
		{pos = Vector3.new(-200, 560, 100), look = Vector3.new(-35, 501, -5)},
		{pos = Vector3.new(100, 560, 150), look = Vector3.new(31, 501, 125)},
		{pos = Vector3.new(250, 560, 300), look = Vector3.new(200, 501, 250)},
		{pos = Vector3.new(-100, 560, 420), look = Vector3.new(-55, 501, 400)},
		{pos = Vector3.new(-150, 560, 250), look = Vector3.new(-210, 501, 215)},
	}

	camera.CameraType = Enum.CameraType.Scriptable
	local duration = 10
	local tpw = duration / #waypoints
	for i, wp in ipairs(waypoints) do
		if not cinematicActive then break end
		if i == 1 then
			camera.CFrame = CFrame.new(wp.pos, wp.look)
		else
			local tween = TweenService:Create(camera, TweenInfo.new(tpw, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = CFrame.new(wp.pos, wp.look)})
			tween:Play()
			tween.Completed:Wait()
		end
		if i < #waypoints and cinematicActive then task.wait(tpw * 0.3) end
	end

	cinematicActive = false
	cinematicLabel.Visible = false
	camera.CameraType = Enum.CameraType.Custom
end

local function stopCinematic()
	cinematicActive = false
	cinematicLabel.Visible = false
	camera.CameraType = Enum.CameraType.Custom
end

-- =================================================================
-- INFECTION OVERLAY
-- =================================================================
local infectionActive = false
local function startInfection(duration)
	infectionActive = true
	infectionOverlay.Visible = true
	infectionText.Text = "INFECTION IN PROGRESS..."
	infectionBar.Size = UDim2.new(0, 0, 1, 0)
	local fadeIn = TweenService:Create(infectionOverlay, TweenInfo.new(1), {BackgroundTransparency = 0.5})
	fadeIn:Play()
	local barTween = TweenService:Create(infectionBar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(1, 0, 1, 0)})
	barTween:Play()
	task.spawn(function()
		while infectionActive do
			local p = TweenService:Create(infectionOverlay, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {BackgroundTransparency = 0.3})
			p:Play() p.Completed:Wait()
			if not infectionActive then break end
			p = TweenService:Create(infectionOverlay, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {BackgroundTransparency = 0.6})
			p:Play() p.Completed:Wait()
		end
	end)
	task.wait(duration)
	infectionActive = false
	infectionText.Text = "INFECTED!"
	task.wait(1)
	local fadeOut = TweenService:Create(infectionOverlay, TweenInfo.new(1), {BackgroundTransparency = 1})
	fadeOut:Play()
	fadeOut.Completed:Wait()
	infectionOverlay.Visible = false
end

local function stopInfection()
	infectionActive = false
	infectionOverlay.Visible = false
	infectionOverlay.BackgroundTransparency = 1
end

-- =================================================================
-- SEEKER FREEZE
-- =================================================================
local function freezeCharacter()
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = 0 hum.JumpPower = 0 hum.JumpHeight = 0 end
end

local function unfreezeCharacter()
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = 16 hum.JumpPower = 50 hum.JumpHeight = 7.2 end
end

-- =================================================================
-- VOTE BUTTONS
-- =================================================================
local voteButtons = {}
local voteCounts = {}
for i = 1, 4 do
	local optFrame = votingOptions:WaitForChild("Option" .. i)
	voteButtons[i] = optFrame:WaitForChild("Button")
	voteCounts[i] = optFrame:WaitForChild("VoteCount")
	voteButtons[i].MouseButton1Click:Connect(function()
		mapVote:FireServer(i)
		for j = 1, 4 do
			if j == i then
				voteButtons[j].Parent.BackgroundTransparency = 0
				voteButtons[j].TextColor3 = COL_GREEN_BR
			else
				voteButtons[j].Parent.BackgroundTransparency = 0.1
				voteButtons[j].TextColor3 = COL_TEXT
			end
		end
	end)
end

-- =================================================================
-- GAME EVENT HANDLER
-- =================================================================
gameEvent.OnClientEvent:Connect(function(event, data)
	if event == "votingStart" then
		showVoting()
		votingResult.Visible = false
		votingResult.Text = ""
		for i = 1, 4 do
			voteButtons[i].Parent.BackgroundTransparency = 0.1
			voteButtons[i].TextColor3 = COL_TEXT
			voteCounts[i].Text = "0"
			voteButtons[i].Text = data.options[i] or ("Option " .. i)
		end
		votingTimer.Text = "Vote now! " .. data.duration .. "s"

	elseif event == "votingUpdate" then
		for i = 1, 4 do voteCounts[i].Text = tostring(data[i] or 0) end

	elseif event == "votingTimer" then
		votingTimer.Text = "Vote now! " .. data .. "s"

	elseif event == "votingEnd" then
		votingTimer.Text = ""
		if data.restart then
			votingResult.Text = data.winner .. " not available! Revoting..."
			votingResult.TextColor3 = COL_RED_BR
			votingResult.Visible = true
		else
			showSelected(data.winner)
		end

	elseif event == "cinematicStart" then
		hideLobby()
		task.spawn(startCinematic, data)

	elseif event == "cinematicEnd" then
		stopCinematic()

	elseif event == "infectionStart" then
		task.spawn(startInfection, data)

	elseif event == "infectionEnd" then
		stopInfection()

	elseif event == "mapAnnouncement" then
		task.spawn(showAnnouncement, data)

	elseif event == "notification" then
		showNotification(data)

	elseif event == "timer" then
		timerLabel.Text = data
		timerLabel.Visible = true
		if string.find(data, "Time:") then
			hideLobby()
		elseif string.find(data, "Waiting") then
			statusText.Text = "Waiting for players..."
			showLobby()
		elseif string.find(data, "Next vote") then
			statusText.Text = "Intermission"
			showLobby()
		end

	elseif event == "roundEnd" then
		showNotification(data)
		stopInfection()
		stopCinematic()
		statusText.Text = "Round Over!"
		task.wait(5)
		showLobby()

	elseif event == "seekerFreeze" then
		freezeCharacter()

	elseif event == "seekerUnfreeze" then
		unfreezeCharacter()

	elseif event == "coinsUpdate" then
		coinsLabel.Text = tostring(data)
	end
end)

-- =================================================================
-- BUTTON HANDLERS
-- =================================================================
local function showPlaceholder(title)
	showNotification(title .. " - Coming Soon!")
end
premiumShopBtn.MouseButton1Click:Connect(function() showPlaceholder("Premium Shop") end)
notesBtn.MouseButton1Click:Connect(function() showPlaceholder("Notes") end)
shopBtn.MouseButton1Click:Connect(function() showPlaceholder("Shop") end)
mapsBtn.MouseButton1Click:Connect(function() showPlaceholder("Maps") end)

-- =================================================================
-- INIT
-- =================================================================
showLobby()
print("[MainUI] v14 loaded - Hide From The Infected Killer!")
