-- MainUIHandler v3 - Hide From The Infected Killer!
-- Piggy-style: fully opaque lobby screen, no game world visible in menu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local gameEvent = ReplicatedStorage:WaitForChild("GameEvent")
local mapVote = ReplicatedStorage:WaitForChild("MapVote")

local gui = script.Parent
local background = gui:WaitForChild("Background")
local topBar = gui:WaitForChild("TopBar")
local bottomBar = gui:WaitForChild("BottomBar")
local centerPanel = gui:WaitForChild("CenterPanel")
local votingPanel = gui:WaitForChild("VotingPanel")
local timerLabel = gui:WaitForChild("TimerLabel")
local announceFrame = gui:WaitForChild("AnnounceFrame")
local announceText = announceFrame:WaitForChild("AnnounceText")
local notifLabel = gui:WaitForChild("NotifLabel")
local infectionOverlay = gui:WaitForChild("InfectionOverlay")
local infectionText = infectionOverlay:WaitForChild("InfectionText")
local infectionProgress = infectionOverlay:WaitForChild("InfectionProgress")
local infectionBar = infectionProgress:WaitForChild("InfectionBar")
local cinematicLabel = gui:WaitForChild("CinematicLabel")

local gameTitle = centerPanel:WaitForChild("GameTitle")
local statusText = centerPanel:WaitForChild("StatusText")
local playersLabel = centerPanel:WaitForChild("PlayerCountFrame"):WaitForChild("PlayersLabel")
local mapLabel = centerPanel:WaitForChild("MapInfoFrame"):WaitForChild("MapLabel")
local hintLabel = centerPanel:WaitForChild("HintLabel")

local coinsLabel = topBar:WaitForChild("CoinsFrame"):WaitForChild("CoinsLabel")
local settingsBtn = topBar:WaitForChild("SettingsBtn")
local shopBtn = topBar:WaitForChild("ShopBtn")
local skinsBtn = bottomBar:WaitForChild("SkinsBtn")
local mapsBtn = bottomBar:WaitForChild("MapsBtn")
local notesBtn = bottomBar:WaitForChild("NotesBtn")

local votingTitle = votingPanel:WaitForChild("VotingTitle")
local votingTimer = votingPanel:WaitForChild("VotingTimer")
local votingOptions = votingPanel:WaitForChild("VotingOptions")
local votingResult = votingPanel:WaitForChild("VotingResult")

local COL_RED = Color3.fromRGB(140, 25, 25)
local COL_RED_BR = Color3.fromRGB(180, 35, 35)
local COL_GREEN = Color3.fromRGB(25, 70, 35)
local COL_GREEN_BR = Color3.fromRGB(35, 90, 45)

-- === Lobby mode: show opaque background + center panel ===
local function showLobby()
	background.Visible = true
	topBar.Visible = true
	bottomBar.Visible = true
	centerPanel.Visible = true
end

-- === Game mode: hide everything except timer/HUD ===
local function hideLobby()
	background.Visible = false
	centerPanel.Visible = false
	votingPanel.Visible = false
end

-- === Update player count ===
local function updatePlayerCount()
	playersLabel.Text = "Players: " .. #Players:GetPlayers()
end

Players.PlayerAdded:Connect(updatePlayerCount)
Players.PlayerRemoving:Connect(updatePlayerCount)
updatePlayerCount()

-- === Notification ===
local notifHideTask = nil
local function showNotification(text)
	notifLabel.Text = text
	notifLabel.Visible = true
	notifLabel.TextTransparency = 0
	notifLabel.BackgroundTransparency = 0
	if notifHideTask then task.cancel(notifHideTask) end
	notifHideTask = task.delay(4, function()
		local tween = TweenService:Create(notifLabel, TweenInfo.new(0.5), {TextTransparency = 1, BackgroundTransparency = 1})
		tween:Play()
		tween.Completed:Connect(function() notifLabel.Visible = false end)
	end)
end

-- === Announcement ===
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

-- === Cinematic camera ===
local cinematicActive = false

local function startCinematic(mapName)
	cinematicActive = true
	cinematicLabel.Visible = true
	cinematicLabel.Text = mapName
	hideLobby()
	task.wait(0.5)
	local map = Workspace:FindFirstChild("Abandoned Camp Map")
	if not map then cinematicActive = false cinematicLabel.Visible = false return end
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

-- === Infection overlay ===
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

-- === Seeker freeze ===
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

-- === Vote buttons ===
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
				voteButtons[j].Parent.BackgroundTransparency = 0.3
				voteButtons[j].TextColor3 = Color3.fromRGB(200, 210, 195)
			end
		end
	end)
end

-- === GameEvent handler ===
gameEvent.OnClientEvent:Connect(function(event, data)
	if event == "votingStart" then
		-- Still in lobby, show voting panel over background
		centerPanel.Visible = false
		votingPanel.Visible = true
		votingResult.Visible = false
		votingResult.Text = ""
		for i = 1, 4 do
			voteButtons[i].Parent.BackgroundTransparency = 0.3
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
			votingResult.Text = data.winner .. " is not available yet! Revoting..."
			votingResult.TextColor3 = COL_RED_BR
		else
			votingResult.Text = data.winner .. " selected!"
			votingResult.TextColor3 = COL_GREEN_BR
		end
		votingResult.Visible = true
		task.wait(3)
		votingPanel.Visible = false

	elseif event == "cinematicStart" then
		-- Leave lobby: hide background, show game world for cinematic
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
		mapLabel.Text = "Current Map: " .. data

	elseif event == "notification" then
		showNotification(data)

	elseif event == "timer" then
		timerLabel.Text = data
		timerLabel.Visible = true
		if string.find(data, "Time:") then
			-- Round active: hide lobby completely
			hideLobby()
		elseif string.find(data, "Waiting") then
			statusText.Text = "Waiting for players..."
			hintLabel.Text = "Need at least 2 players to start!"
			showLobby()
		elseif string.find(data, "Next vote") then
			statusText.Text = "Intermission"
			hintLabel.Text = "Vote for the next map to begin!"
			showLobby()
		end

	elseif event == "roundEnd" then
		showNotification(data)
		stopInfection()
		stopCinematic()
		statusText.Text = "Round Over!"
		hintLabel.Text = "Next vote starting soon..."
		-- Return to lobby after a delay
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

-- === Button handlers ===
local function showPlaceholder(title)
	showNotification(title .. " - Coming Soon!")
end

settingsBtn.MouseButton1Click:Connect(function() showPlaceholder("Settings") end)
shopBtn.MouseButton1Click:Connect(function() showPlaceholder("Gamepass Shop") end)
skinsBtn.MouseButton1Click:Connect(function() showPlaceholder("Skins") end)
mapsBtn.MouseButton1Click:Connect(function() showPlaceholder("Maps") end)
notesBtn.MouseButton1Click:Connect(function() showPlaceholder("Notes") end)

-- Start in lobby mode
showLobby()
print("[MainUI] v3 loaded - Piggy-style opaque lobby")
