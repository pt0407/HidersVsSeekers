--[[
	GameUI
	Client-side HUD for the Hider/Seeker game.
	Shows team indicator, spectate button,
	and hides ACS HUD for non-seekers.
	Timer/notifications are handled by AnnouncementGui.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local adminAction = ReplicatedStorage:WaitForChild("AdminAction")

-- Admins (must match RoundManager's list)
local ADMINS = {
	"pt907",
}

local function isAdmin()
	for _, name in ipairs(ADMINS) do
		if player.Name:lower() == name:lower() then
			return true
		end
	end
	return false
end

-- Create ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GameUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Team label (top left)
local teamLabel = Instance.new("TextLabel")
teamLabel.Name = "TeamLabel"
teamLabel.Size = UDim2.new(0, 160, 0, 35)
teamLabel.Position = UDim2.new(0, 10, 0, 60)
teamLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
teamLabel.BackgroundTransparency = 0.3
teamLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
teamLabel.TextScaled = true
teamLabel.Font = Enum.Font.GothamBold
teamLabel.Text = "No Team"
teamLabel.Parent = screenGui

local teamCorner = Instance.new("UICorner")
teamCorner.CornerRadius = UDim.new(0, 8)
teamCorner.Parent = teamLabel

-- Spectate button (below team label)
local spectateBtn = Instance.new("TextButton")
spectateBtn.Name = "SpectateButton"
spectateBtn.Size = UDim2.new(0, 160, 0, 30)
spectateBtn.Position = UDim2.new(0, 10, 0, 100)
spectateBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
spectateBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
spectateBtn.TextScaled = true
spectateBtn.Font = Enum.Font.GothamMedium
spectateBtn.Text = "Spectate"
spectateBtn.AutoButtonColor = true
spectateBtn.Parent = screenGui

local spectateCorner = Instance.new("UICorner")
spectateCorner.CornerRadius = UDim.new(0, 8)
spectateCorner.Parent = spectateBtn

-- Update team label when team changes
local function updateTeamLabel()
	if player.Team then
		teamLabel.Text = player.Team.Name
		teamLabel.TextColor3 = player.Team.TeamColor.Color
	else
		teamLabel.Text = "No Team"
		teamLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end

player:GetPropertyChangedSignal("Team"):Connect(updateTeamLabel)
updateTeamLabel()

----------------------------------------------------------------
-- Hide ACS GunHUD for hiders/spectators
-- The ACS StatusUI shows a gun HUD at the bottom by default.
-- We hide it when the player is not a seeker with a weapon.
----------------------------------------------------------------

local RunService = game:GetService("RunService")
local playerGui = player:WaitForChild("PlayerGui")

RunService.RenderStepped:Connect(function()
	local statusUI = playerGui:FindFirstChild("StatusUI")
	if not statusUI then return end

	local isSeeker = player.Team and player.Team.Name == "Seekers"
	local isHider  = player.Team and player.Team.Name == "Hiders"
	local hasWeapon = false
	if player.Character then
		for _, child in ipairs(player.Character:GetChildren()) do
			if child:IsA("Tool") then
				hasWeapon = true
				break
			end
		end
	end

	local shouldHide = not (isSeeker and hasWeapon)

	local gunHUD = statusUI:FindFirstChild("GunHUD")
	if gunHUD then
		gunHUD.Visible = not shouldHide
	end

	local mainFrame = statusUI:FindFirstChild("MainFrame")
	if mainFrame then
		mainFrame.Visible = not shouldHide
	end

	-- Force first person for hiders AND seekers (no zoom out / 3rd person)
	local isPlaying = isSeeker or isHider
	player.CameraMode = isPlaying and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
end)

----------------------------------------------------------------
-- Spectate button
----------------------------------------------------------------

spectateBtn.MouseButton1Click:Connect(function()
	adminAction:FireServer("team", "Spectators")
end)

----------------------------------------------------------------
-- Admin Menu (only visible to admins)
----------------------------------------------------------------

if isAdmin() then
	local adminFrame = Instance.new("Frame")
	adminFrame.Name = "AdminMenu"
	adminFrame.Size = UDim2.new(0, 160, 0, 250)
	adminFrame.Position = UDim2.new(0, 10, 0, 138)
	adminFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	adminFrame.BackgroundTransparency = 0.1
	adminFrame.BorderSizePixel = 0
	adminFrame.Parent = screenGui

	local adminCorner = Instance.new("UICorner")
	adminCorner.CornerRadius = UDim.new(0, 8)
	adminCorner.Parent = adminFrame

	local adminTitle = Instance.new("TextLabel")
	adminTitle.Name = "Title"
	adminTitle.Size = UDim2.new(1, 0, 0, 25)
	adminTitle.Position = UDim2.new(0, 0, 0, 0)
	adminTitle.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	adminTitle.BackgroundTransparency = 0.5
	adminTitle.TextColor3 = Color3.fromRGB(255, 200, 0)
	adminTitle.TextScaled = true
	adminTitle.Font = Enum.Font.GothamBold
	adminTitle.Text = "ADMIN"
	adminTitle.Parent = adminFrame

	local adminCorner2 = Instance.new("UICorner")
	adminCorner2.CornerRadius = UDim.new(0, 8)
	adminCorner2.Parent = adminTitle

	local function makeButton(name, text, posY, parent, callback)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.new(1, -10, 0, 25)
		btn.Position = UDim2.new(0, 5, 0, posY)
		btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.TextScaled = true
		btn.Font = Enum.Font.GothamMedium
		btn.Text = text
		btn.AutoButtonColor = true
		btn.Parent = parent

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = btn

		btn.MouseButton1Click:Connect(callback)
		return btn
	end

	makeButton("TeamHiders", "Me -> Hiders", 30, adminFrame, function()
		adminAction:FireServer("team", "Hiders")
	end)
	makeButton("TeamSeekers", "Me -> Seekers", 60, adminFrame, function()
		adminAction:FireServer("team", "Seekers")
	end)
	makeButton("TeamSpectators", "Me -> Spectators", 90, adminFrame, function()
		adminAction:FireServer("team", "Spectators")
	end)

	makeButton("StartRound", "Start Round", 120, adminFrame, function()
		adminAction:FireServer("startround")
	end)
	makeButton("EndRound", "End Round", 150, adminFrame, function()
		adminAction:FireServer("endround")
	end)

	-- Player team assignment submenu
	local playerListFrame = Instance.new("ScrollingFrame")
	playerListFrame.Name = "PlayerListFrame"
	playerListFrame.Size = UDim2.new(0, 160, 0, 200)
	playerListFrame.Position = UDim2.new(1, 5, 0, 0)
	playerListFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	playerListFrame.BackgroundTransparency = 0.1
	playerListFrame.BorderSizePixel = 0
	playerListFrame.ScrollBarThickness = 4
	playerListFrame.Visible = false
	playerListFrame.Parent = adminFrame

	local plfCorner = Instance.new("UICorner")
	plfCorner.CornerRadius = UDim.new(0, 8)
	plfCorner.Parent = playerListFrame

	local plfTitle = Instance.new("TextLabel")
	plfTitle.Name = "Title"
	plfTitle.Size = UDim2.new(1, 0, 0, 25)
	plfTitle.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	plfTitle.BackgroundTransparency = 0.5
	plfTitle.TextColor3 = Color3.fromRGB(255, 200, 0)
	plfTitle.TextScaled = true
	plfTitle.Font = Enum.Font.GothamBold
	plfTitle.Text = "Set Player Team"
	plfTitle.Parent = playerListFrame

	local plfClose = Instance.new("TextButton")
	plfClose.Name = "Close"
	plfClose.Size = UDim2.new(0, 25, 0, 25)
	plfClose.Position = UDim2.new(1, -25, 0, 0)
	plfClose.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	plfClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	plfClose.TextScaled = true
	plfClose.Font = Enum.Font.GothamBold
	plfClose.Text = "X"
	plfClose.Parent = playerListFrame
	plfClose.MouseButton1Click:Connect(function()
		playerListFrame.Visible = false
	end)

	local function refreshPlayerList()
		for _, child in ipairs(playerListFrame:GetChildren()) do
			if child.Name ~= "Title" and child.Name ~= "Close" then
				child:Destroy()
			end
		end

		local yOff = 30
		for _, p in ipairs(Players:GetPlayers()) do
			local pLabel = Instance.new("TextLabel")
			pLabel.Name = p.Name
			pLabel.Size = UDim2.new(1, -10, 0, 20)
			pLabel.Position = UDim2.new(0, 5, 0, yOff)
			pLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
			pLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			pLabel.TextScaled = true
			pLabel.Font = Enum.Font.GothamMedium
			pLabel.Text = p.Name .. " (" .. (p.Team and p.Team.Name or "None") .. ")"
			pLabel.Parent = playerListFrame
			yOff = yOff + 50

			local function makeTeamBtn(text, teamName, xOff)
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(0, 48, 0, 20)
				btn.Position = UDim2.new(0, xOff, 0, yOff - 25)
				btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				btn.TextScaled = true
				btn.Font = Enum.Font.GothamMedium
				btn.Text = text
				btn.Parent = playerListFrame
				btn.MouseButton1Click:Connect(function()
					adminAction:FireServer("setteam", p.Name, teamName)
				end)
				return btn
			end
			makeTeamBtn("H", "Hiders", 5)
			makeTeamBtn("S", "Seekers", 56)
			makeTeamBtn("X", "Spectators", 107)
		end
		playerListFrame.CanvasSize = UDim2.new(0, 0, 0, yOff)
	end

	makeButton("SetPlayerTeam", "Set Player Team", 180, adminFrame, function()
		playerListFrame.Visible = not playerListFrame.Visible
		if playerListFrame.Visible then
			refreshPlayerList()
		end
	end)

	Players.PlayerAdded:Connect(function() if playerListFrame.Visible then refreshPlayerList() end end)
	Players.PlayerRemoving:Connect(function() if playerListFrame.Visible then refreshPlayerList() end end)

	makeButton("Respawn", "Respawn", 210, adminFrame, function()
		adminAction:FireServer("respawn")
	end)
end
