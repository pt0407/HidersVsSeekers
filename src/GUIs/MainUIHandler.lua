-- MainUIHandler v7 - Hide From The Infected Killer!
-- Hides ACS HUD in lobby, cycles between map showcase viewpoints with atmosphere

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local gameEvent = ReplicatedStorage:WaitForChild("GameEvent")
local mapVote = ReplicatedStorage:WaitForChild("MapVote")

local gui = script.Parent
local background = gui:WaitForChild("Background")
local viewport = gui:WaitForChild("MapViewport")
local topBar = gui:WaitForChild("TopBar")
local bottomBar = gui:WaitForChild("BottomBar")
local gameTitle = gui:WaitForChild("GameTitle")
local statusText = gui:WaitForChild("StatusText")
local playerCountLabel = gui:WaitForChild("PlayerCount")
local votingPanel = gui:WaitForChild("VotingPanel")
local selectedOverlay = gui:WaitForChild("SelectedOverlay")
local selectedText = selectedOverlay:WaitForChild("SelectedText")
local loadingBarBg = selectedOverlay:WaitForChild("LoadingBarBg")
local loadingBar = loadingBarBg:WaitForChild("LoadingBar")
local timerLabel = gui:WaitForChild("TimerLabel")
local announceFrame = gui:WaitForChild("AnnounceFrame")
local announceText = announceFrame:WaitForChild("AnnounceText")
local notifLabel = gui:WaitForChild("NotifLabel")
local infectionOverlay = gui:WaitForChild("InfectionOverlay")
local infectionText = infectionOverlay:WaitForChild("InfectionText")
local infectionProgress = infectionOverlay:WaitForChild("InfectionProgress")
local infectionBar = infectionProgress:WaitForChild("InfectionBar")
local cinematicLabel = gui:WaitForChild("CinematicLabel")

local coinsLabel = topBar:WaitForChild("CoinsFrame"):WaitForChild("CoinsLabel")
local premiumShopBtn = topBar:WaitForChild("PremiumShopBtn")
local notesBtn = topBar:WaitForChild("NotesBtn")
local shopBtn = bottomBar:WaitForChild("BtnContainer"):WaitForChild("ShopBtn")
local mapsBtn = bottomBar:WaitForChild("BtnContainer"):WaitForChild("MapsBtn")

local votingTimer = votingPanel:WaitForChild("VotingTimer")
local votingOptions = votingPanel:WaitForChild("VotingOptions")
local votingResult = votingPanel:WaitForChild("VotingResult")

local COL_RED = Color3.fromRGB(140, 25, 25)
local COL_RED_BR = Color3.fromRGB(180, 35, 35)
local COL_GREEN = Color3.fromRGB(25, 70, 35)
local COL_GREEN_BR = Color3.fromRGB(35, 90, 45)

-- =================================================================
-- ACS HUD MANAGEMENT - hide in lobby, show in round
-- =================================================================
local acsHUDs = nil

local function findACSHUDs()
	local engine = ReplicatedStorage:FindFirstChild("ACS_Engine")
	if not engine then return nil end
	local hud = engine:FindFirstChild("HUD")
	if not hud then return nil end
	return hud
end

local function hideACSHUDs()
	local playerGui = player:WaitForChild("PlayerGui")
	for _, name in ipairs({"StatusUI", "CombatLog", "GPShud"}) do
		local sg = playerGui:FindFirstChild(name)
		if sg and sg:IsA("ScreenGui") then
			sg.Enabled = false
		end
	end
end

local function showACSHUDs()
	local playerGui = player:WaitForChild("PlayerGui")
	for _, name in ipairs({"StatusUI", "CombatLog", "GPShud"}) do
		local sg = playerGui:FindFirstChild(name)
		if sg and sg:IsA("ScreenGui") then
			sg.Enabled = true
		end
	end
end

-- =================================================================
-- VIEWPORT MAP SHOWCASE - cycle between viewpoints of key elements
-- =================================================================
local vpCamera = viewport.CurrentCamera
local viewportModel = nil
local showcaseActive = false
local showcaseThread = nil

local showcaseViewpoints = {
	{pos = Vector3.new(250, 560, 180), look = Vector3.new(275, 530, 167), name = "Watchtower"},
	{pos = Vector3.new(120, 520, 170), look = Vector3.new(110, 502, 159), name = "Fallen Soldiers"},
	{pos = Vector3.new(50, 560, 280), look = Vector3.new(80, 520, 240), name = "The Forest"},
	{pos = Vector3.new(230, 530, 70), look = Vector3.new(240, 510, 79), name = "Abandoned Camp"},
	{pos = Vector3.new(160, 525, 100), look = Vector3.new(149, 505, 88), name = "Old Bonfire"},
	{pos = Vector3.new(100, 600, 350), look = Vector3.new(31, 501, 200), name = "Abandoned Camp"},
}

local function loadMapIntoViewport()
	if viewportModel then viewportModel:Destroy() end

	local mapPreview = ReplicatedStorage:WaitForChild("MapPreview", 30)
	if not mapPreview then
		warn("[MainUI] MapPreview not found")
		return
	end

	viewportModel = mapPreview:Clone()
	viewportModel.Parent = viewport
	print("[MainUI] Loaded map into viewport: " .. #viewportModel:GetChildren() .. " children")
end

local function startShowcase()
	if showcaseActive then return end
	showcaseActive = true

	if not viewportModel then
		loadMapIntoViewport()
	end

	showcaseThread = task.spawn(function()
		local currentIndex = 1
		local timePerView = 6

		while showcaseActive do
			local vp = showcaseViewpoints[currentIndex]
			if vp and vpCamera then
				vpCamera.CFrame = CFrame.new(vp.pos, vp.look)

				local startTime = tick()
				while tick() - startTime < timePerView and showcaseActive do
					local progress = (tick() - startTime) / timePerView
					local drift = math.sin(progress * math.pi) * 15
					local baseCFrame = CFrame.new(vp.pos, vp.look)
					local rotatedCFrame = baseCFrame * CFrame.Angles(0, math.rad(drift * 0.5), 0)
					vpCamera.CFrame = CFrame.new(vp.pos, rotatedCFrame.LookVector * 300 + vp.pos)
					task.wait(0.03)
				end
			end

			currentIndex = currentIndex + 1
			if currentIndex > #showcaseViewpoints then
				currentIndex = 1
			end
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
	background.Visible = true
	viewport.Visible = true
	topBar.Visible = true
	bottomBar.Visible = true
	gameTitle.Visible = true
	statusText.Visible = true
	playerCountLabel.Visible = true
	votingPanel.Visible = false
	selectedOverlay.Visible = false
	timerLabel.Visible = false
	hideACSHUDs()
	startShowcase()
end

local function hideLobby()
	background.Visible = false
	viewport.Visible = false
	topBar.Visible = false
	bottomBar.Visible = false
	gameTitle.Visible = false
	statusText.Visible = false
	playerCountLabel.Visible = false
	votingPanel.Visible = false
	selectedOverlay.Visible = false
	stopShowcase()
	showACSHUDs()
end

local function showVoting()
	background.Visible = true
	viewport.Visible = true
	topBar.Visible = true
	bottomBar.Visible = true
	gameTitle.Visible = false
	statusText.Visible = false
	playerCountLabel.Visible = false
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
			tween:Play() tween.Completed:Wait()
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
	fadeOut:Play() fadeOut.Completed:Wait()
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
				voteButtons[j].TextColor3 = Color3.fromRGB(200, 210, 195)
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
			voteButtons[i].TextColor3 = Color3.fromRGB(200, 210, 195)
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
-- INIT: Start in lobby, hide ACS HUD
-- =================================================================
showLobby()
print("[MainUI] v7 loaded - Hide From The Infected Killer!")
