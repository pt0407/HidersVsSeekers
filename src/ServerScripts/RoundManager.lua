--[[
	RoundManager - Hider/Seeker Game
	---------------------------------
	- Rounds last 2 minutes (120s)
	- Seekers frozen for first 15 seconds (infection phase: 2:00 to 1:45)
	- After voting ends, 10s cinematic camera flythrough before spawning
	- Every 30 seconds all alive players are pinged (highlight through walls)
	- Seekers: forced gun equip (R700 hunting rifle)
	- Hiders: 120 HP, flashlight, eliminated on death (out for the round)
	- Seekers win by eliminating all hiders; Hiders win by surviving the timer
]]

local Players           = game:GetService("Players")
local ServerStorage     = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams             = game:GetService("Teams")
local Debris            = game:GetService("Debris")
local Lighting          = game:GetService("Lighting")
local ServerScriptService = game:GetService("ServerScriptService")
local sss               = ServerScriptService

local TOOLS          = ServerStorage:WaitForChild("TOOLS")
local Maps           = ServerStorage:WaitForChild("Maps")
local abandonedCamp  = Maps:WaitForChild("AbandonedCamp")
local hidersTeam     = Teams:WaitForChild("Hiders")
local seekersTeam    = Teams:WaitForChild("Seekers")
local spectatorsTeam = Teams:WaitForChild("Spectators")
local gameEvent      = ReplicatedStorage:WaitForChild("GameEvent")
local adminAction    = ReplicatedStorage:WaitForChild("AdminAction")
local mapVote        = ReplicatedStorage:WaitForChild("MapVote")

local SEEKER_WEAPON = "R700"

local ROUND_DURATION      = 120
local SEEKER_FREEZE_TIME  = 15
local CINEMATIC_DURATION  = 10
local PING_INTERVAL       = 30
local PING_DURATION       = 3
local INTERMISSION_TIME   = 10
local SEEKER_RESPAWN_TIME = 3
local MIN_PLAYERS         = 2

local ADMINS = { "pt907", "ptisaalt" }

local roundActive   = false
local roundTime      = 0
local timeSincePing  = 0
local seekerKills    = {}
local testingMode    = false
local mapLoaded      = false
local originalLighting = {}
local seekerFrozen   = false

local MAP_OPTIONS = {
	{name = "Abandoned Camp", isPlaceholder = false},
	{name = "Placeholder Map 2", isPlaceholder = true},
	{name = "Placeholder Map 3", isPlaceholder = true},
	{name = "Placeholder Map 4", isPlaceholder = true},
}
local VOTING_DURATION = 15
local votingActive   = false
local currentVotes   = {}
local voteCounts     = {0, 0, 0, 0}

local savedWorkspaceObjects = {}

local endRound, startRound, pingAllPlayers

Players.RespawnTime = 99999
Players.CharacterAutoLoads = false

local function applyPresetSkin(character, player)
	-- Get the player's selected skin from CoinSystem cache
	local skinSystem = ServerScriptService:FindFirstChild("CoinSystem")
	local selectedSkin = "John"
	if skinSystem then
		local skinQuery = ReplicatedStorage:FindFirstChild("SkinQuery")
		if skinQuery then
			local ok, result = pcall(function() return skinQuery:InvokeServer(player) end)
			if ok and result then selectedSkin = result end
		end
	end

	local skinConfig = require(ReplicatedStorage:FindFirstChild("SkinConfig"))
	local skin = skinConfig.Skins[selectedSkin] or skinConfig.Skins[skinConfig.DefaultSkin]

	-- Seekers on Abandoned Camp are forced to Ranger Silas (infected ranger)
	if player.Team == seekersTeam and mapLoaded then
		skin = skinConfig.Skins[skinConfig.SeekerSkin]
	end

	if skin.isRanger then
		-- Build R6 ranger: apply ranger shirt/pants to R6 body
		local shirt = character:FindFirstChildOfClass("Shirt")
		if not shirt then
			shirt = Instance.new("Shirt")
			shirt.Parent = character
		end
		shirt.ShirtTemplate = "http://www.roblox.com/asset/?id=" .. skin.shirtId

		local pants = character:FindFirstChildOfClass("Pants")
		if not pants then
			pants = Instance.new("Pants")
			pants.Parent = character
		end
		pants.PantsTemplate = "http://www.roblox.com/asset/?id=" .. skin.pantsId

		-- Apply body color
		local bc = character:FindFirstChildOfClass("BodyColors")
		if bc then
			bc.HeadColor3 = skin.bodyColor
			bc.TorsoColor3 = skin.bodyColor
			bc.LeftArmColor3 = skin.bodyColor
			bc.RightArmColor3 = skin.bodyColor
			bc.LeftLegColor3 = Color3.fromRGB(34, 34, 34)
			bc.RightLegColor3 = Color3.fromRGB(34, 34, 34)
		end

		-- Add ranger hat accessory
		local hasHat = false
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Accessory") and child.Name:match("Park Ranger") then
				hasHat = true
				break
			end
		end
		if not hasHat then
			local hat = Instance.new("Accessory")
			hat.Name = "Park Ranger"
			local handle = Instance.new("Part")
			handle.Name = "Handle"
			handle.Size = Vector3.new(2, 1, 2)
			handle.Transparency = 0
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshId = "http://www.roblox.com/asset/?id=" .. skin.hatMeshId
			mesh.TextureId = "http://www.roblox.com/asset/?id=" .. skin.hatTextureId
			mesh.Parent = handle
			handle.Parent = hat
			hat.Parent = character
		end
	else
		-- Use R6 model from Workspace.Character Models.Playable
		local modelPath = skin.modelPath
		if modelPath then
			local model = game:GetService(modelPath:match("^(%w+)") or "Workspace")
			for _, part in ipairs(modelPath:split(".")) do
				if part ~= "Workspace" then
					model = model:FindFirstChild(part)
					if not model then break end
				end
			end
			if model and model:IsA("Model") then
				-- Copy appearance components from the preset model
				for _, child in ipairs(model:GetChildren()) do
					if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("BodyColors") or child:IsA("Accessory") or child:IsA("CharacterMesh") then
						-- Remove existing of same type
						for _, existing in ipairs(character:GetChildren()) do
							if existing.ClassName == child.ClassName and existing.Name == child.Name then
								existing:Destroy()
							end
						end
						child:Clone().Parent = character
					end
				end
			end
		end
	end
end

local function loadCharacter(player)
	-- Create an R6 character from the player's appearance (base body)
	local success, humanoidDescription = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(player.UserId)
	end)
	if not success or not humanoidDescription then
		player:LoadCharacter()
		return
	end
	local character = Players:CreateHumanoidModelFromDescription(humanoidDescription, Enum.HumanoidRigType.R6)
	character.Name = player.Name

	-- Apply preset skin (overrides the default appearance)
	local skinOk, skinErr = pcall(function() applyPresetSkin(character, player) end)
	if not skinOk then warn("[SkinSystem] Error applying skin: " .. tostring(skinErr)) end

	local starterCharacterScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
	if starterCharacterScripts then
		for _, child in ipairs(starterCharacterScripts:GetChildren()) do
			child:Clone().Parent = character
		end
	end
	player.Character = character
	character.Parent = workspace
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if humanoidRootPart then
		local spawnPoints = workspace:FindFirstChild("SpawnPoints")
		local targetSpawn = nil
		if spawnPoints then
			if player.Team == seekersTeam then
				targetSpawn = spawnPoints:FindFirstChild("SeekerSpawn")
			elseif player.Team == hidersTeam then
				local hiderSpawns = {}
				for _, sp in ipairs(spawnPoints:GetChildren()) do
					if sp.Name:match("HiderSpawn") then
						table.insert(hiderSpawns, sp)
					end
				end
				if #hiderSpawns > 0 then
					targetSpawn = hiderSpawns[math.random(#hiderSpawns)]
				end
			end
		end
		if not targetSpawn then
			targetSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
		end
		if targetSpawn then
			humanoidRootPart.CFrame = targetSpawn.CFrame + Vector3.new(0, 5, 0)
		end
	end
end

local function broadcast(event, data)
	gameEvent:FireAllClients(event, data)
end

local function broadcastToTeam(team, event, data)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Team == team then
			gameEvent:FireClient(p, event, data)
		end
	end
end

local function saveAtmosphere()
	originalLighting = {
		TimeOfDay = Lighting.TimeOfDay, ClockTime = Lighting.ClockTime,
		Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
		Brightness = Lighting.Brightness, FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor,
		ExposureCompensation = Lighting.ExposureCompensation,
		EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
		EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
	}
	local atmosphere = Lighting:FindFirstChild("Atmosphere")
	if atmosphere then
		originalLighting.Atmosphere = {
			Density = atmosphere.Density, Color = atmosphere.Color,
			Decay = atmosphere.Decay, Glare = atmosphere.Glare, Haze = atmosphere.Haze,
		}
	end
	local sunRays = Lighting:FindFirstChild("SunRays")
	if sunRays then originalLighting.SunRaysIntensity = sunRays.Intensity end
end

local function applyNightAtmosphere()
	Lighting.TimeOfDay = "02:00:00"
	Lighting.ClockTime = 2
	Lighting.Ambient = Color3.fromRGB(45, 50, 60)
	Lighting.OutdoorAmbient = Color3.fromRGB(50, 55, 70)
	Lighting.Brightness = 1
	Lighting.FogStart = 25
	Lighting.FogEnd = 90
	Lighting.FogColor = Color3.fromRGB(80, 85, 95)
	Lighting.ExposureCompensation = -0.2
	Lighting.EnvironmentDiffuseScale = 0.3
	Lighting.EnvironmentSpecularScale = 0.3
	local atmosphere = Lighting:FindFirstChild("Atmosphere")
	if atmosphere then
		atmosphere.Density = 0.35
		atmosphere.Color = Color3.fromRGB(90, 95, 110)
		atmosphere.Decay = Color3.fromRGB(60, 55, 50)
		atmosphere.Glare = 0
		atmosphere.Haze = 3
	end
	local sunRays = Lighting:FindFirstChild("SunRays")
	if sunRays then sunRays.Intensity = 0 end
end

local function restoreAtmosphere()
	Lighting.TimeOfDay = originalLighting.TimeOfDay
	Lighting.ClockTime = originalLighting.ClockTime
	Lighting.Ambient = originalLighting.Ambient
	Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
	Lighting.Brightness = originalLighting.Brightness
	Lighting.FogStart = originalLighting.FogStart
	Lighting.FogEnd = originalLighting.FogEnd
	Lighting.FogColor = originalLighting.FogColor
	Lighting.ExposureCompensation = originalLighting.ExposureCompensation
	Lighting.EnvironmentDiffuseScale = originalLighting.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = originalLighting.EnvironmentSpecularScale
	if originalLighting.Atmosphere then
		local atmosphere = Lighting:FindFirstChild("Atmosphere")
		if atmosphere then
			atmosphere.Density = originalLighting.Atmosphere.Density
			atmosphere.Color = originalLighting.Atmosphere.Color
			atmosphere.Decay = originalLighting.Atmosphere.Decay
			atmosphere.Glare = originalLighting.Atmosphere.Glare
			atmosphere.Haze = originalLighting.Atmosphere.Haze
		end
	end
	if originalLighting.SunRaysIntensity then
		local sunRays = Lighting:FindFirstChild("SunRays")
		if sunRays then sunRays.Intensity = originalLighting.SunRaysIntensity end
	end
end

local function loadMap()
	if mapLoaded then return end
	savedWorkspaceObjects = {}
	for _, child in ipairs(workspace:GetChildren()) do
		if not child:IsA("Camera") and not child:IsA("Terrain") and child.Name ~= "ACS_WorkSpace" and child.Name ~= "DummySpawners" and child.Name ~= "Character Models" and not child:IsA("SpawnLocation") then
			table.insert(savedWorkspaceObjects, child)
			child.Parent = ServerStorage
		end
	end
	local mapTemplate = abandonedCamp:FindFirstChild("Abandoned Camp Map")
	if mapTemplate then mapTemplate:Clone().Parent = workspace end
	local spawnTemplate = abandonedCamp:FindFirstChild("SpawnPoints")
	if spawnTemplate then spawnTemplate:Clone().Parent = workspace end
	saveAtmosphere()
	applyNightAtmosphere()
	mapLoaded = true
	broadcast("mapLoaded", "AbandonedCamp")
	print("[HiderSeeker] Map loaded: Abandoned Camp")
end

local function unloadMap()
	if not mapLoaded then return end
	local map = workspace:FindFirstChild("Abandoned Camp Map")
	if map then map:Destroy() end
	local sp = workspace:FindFirstChild("SpawnPoints")
	if sp then sp:Destroy() end
	for _, obj in ipairs(savedWorkspaceObjects) do
		if obj.Parent then obj.Parent = workspace end
	end
	savedWorkspaceObjects = {}
	restoreAtmosphere()
	mapLoaded = false
	broadcast("mapUnloaded", "AbandonedCamp")
	print("[HiderSeeker] Map unloaded: Abandoned Camp")
end

local function isAdmin(player)
	for _, name in ipairs(ADMINS) do
		if player.Name:lower() == name:lower() then return true end
	end
	return false
end

local function sendToPlayer(player, message)
	gameEvent:FireClient(player, "notification", message)
end

local function switchTeam(player, teamName)
	local team = Teams:FindFirstChild(teamName)
	if not team then sendToPlayer(player, "Invalid team: " .. tostring(teamName)) return end
	player.Team = team
	player:SetAttribute("OutForRound", false)
	loadCharacter(player)
	sendToPlayer(player, "Switched to team: " .. teamName)
end

local function giveWeapon(player, weaponName)
	local toolTemplate = TOOLS:FindFirstChild(weaponName)
	if not toolTemplate then sendToPlayer(player, "Weapon not found: " .. tostring(weaponName)) return end
	if player.Backpack then
		for _, t in ipairs(player.Backpack:GetChildren()) do
			if t:IsA("Tool") then t:Destroy() end
		end
	end
	if player.Character then
		for _, t in ipairs(player.Character:GetChildren()) do
			if t:IsA("Tool") then t:Destroy() end
		end
	end
	local newTool = toolTemplate:Clone()
	newTool.Parent = player.Backpack
	if player.Character then
		local head = player.Character:FindFirstChild("Head")
		if head then
			local existingLight = head:FindFirstChild("SeekerFlashlight")
			if not existingLight then
				local spotLight = Instance.new("SpotLight")
				spotLight.Name = "SeekerFlashlight"
				spotLight.Color = Color3.fromRGB(255, 245, 220)
				spotLight.Range = 80
				spotLight.Brightness = 8
				spotLight.Angle = 50
				spotLight.Face = Enum.NormalId.Front
				spotLight.Enabled = true
				spotLight.Parent = head
			end
		end
	end
	if player.Character and player.Character:FindFirstChild("Humanoid") then
		player.Character.Humanoid:EquipTool(newTool)
	end
	sendToPlayer(player, "Given weapon: " .. weaponName)
end

local function handleAdminAction(player, action, arg, arg2)
	if not isAdmin(player) then return end
	if action == "testingmode" then
		testingMode = not testingMode
		local state = testingMode and "ON" or "OFF"
		broadcast("notification", "Testing mode: " .. state)
	elseif action == "team" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		if not arg then return end
		local teamName = arg:lower()
		if teamName == "hiders" or teamName == "hider" then switchTeam(player, "Hiders")
		elseif teamName == "seekers" or teamName == "seeker" then switchTeam(player, "Seekers")
		elseif teamName == "spectators" or teamName == "spectator" or teamName == "spec" then switchTeam(player, "Spectators")
		else sendToPlayer(player, "Unknown team.") end
	elseif action == "setteam" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		local targetName = arg
		local teamName = arg2
		if not targetName or not teamName then return end
		local targetPlayer
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower() == targetName:lower() then targetPlayer = p break end
		end
		if not targetPlayer then sendToPlayer(player, "Player not found: " .. tostring(targetName)) return end
		local tn = teamName:lower()
		if tn == "hiders" or tn == "hider" then switchTeam(targetPlayer, "Hiders") sendToPlayer(player, targetPlayer.Name .. " set to Hiders")
		elseif tn == "seekers" or tn == "seeker" then switchTeam(targetPlayer, "Seekers") sendToPlayer(player, targetPlayer.Name .. " set to Seekers")
		elseif tn == "spectators" or tn == "spectator" or tn == "spec" then switchTeam(targetPlayer, "Spectators") sendToPlayer(player, targetPlayer.Name .. " set to Spectators")
		else sendToPlayer(player, "Unknown team: " .. teamName) end
	elseif action == "give" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		if not arg then return end
		giveWeapon(player, arg)
	elseif action == "startround" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		if roundActive then sendToPlayer(player, "A round is already active.") return end
		sendToPlayer(player, "Starting round...")
		startRound()
	elseif action == "endround" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		if not roundActive then sendToPlayer(player, "No active round to end.") return end
		endRound("Round ended by admin.")
	elseif action == "respawn" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		loadCharacter(player)
		sendToPlayer(player, "Respawning...")
	elseif action == "ping" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		pingAllPlayers()
	elseif action == "loadmap" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		loadMap()
		sendToPlayer(player, "Map loaded.")
	elseif action == "unloadmap" then
		if not testingMode then sendToPlayer(player, "Testing mode is OFF. Enable it first.") return end
		unloadMap()
		sendToPlayer(player, "Map unloaded.")
	end
end

local function getAliveHiders()
	local alive = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Team == hidersTeam and p.Character and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
			table.insert(alive, p)
		end
	end
	return alive
end

local function getAliveSeekers()
	local alive = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Team == seekersTeam and p.Character and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
			table.insert(alive, p)
		end
	end
	return alive
end

local function clearTools(player)
	if player.Backpack then
		for _, tool in ipairs(player.Backpack:GetChildren()) do
			if tool:IsA("Tool") then tool:Destroy() end
		end
	end
	if player.Character then
		for _, tool in ipairs(player.Character:GetChildren()) do
			if tool:IsA("Tool") then tool:Destroy() end
		end
	end
end

local function giveSeekerWeapon(player)
	local toolTemplate = TOOLS:FindFirstChild(SEEKER_WEAPON)
	if not toolTemplate then return end
	clearTools(player)
	local newTool = toolTemplate:Clone()
	newTool.Parent = player.Backpack
	if player.Character then
		local head = player.Character:FindFirstChild("Head")
		if head then
			local existingLight = head:FindFirstChild("SeekerFlashlight")
			if not existingLight then
				local spotLight = Instance.new("SpotLight")
				spotLight.Name = "SeekerFlashlight"
				spotLight.Color = Color3.fromRGB(255, 245, 220)
				spotLight.Range = 80
				spotLight.Brightness = 8
				spotLight.Angle = 50
				spotLight.Face = Enum.NormalId.Front
				spotLight.Enabled = true
				spotLight.Parent = head
			end
		end
	end
	if player.Character and player.Character:FindFirstChild("Humanoid") then
		player.Character.Humanoid:EquipTool(newTool)
	end
	newTool.Unequipped:Connect(function()
		task.wait(0.1)
		if newTool.Parent == player.Backpack and player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
			player.Character.Humanoid:EquipTool(newTool)
		end
	end)
end

local function freezeSeekers()
	seekerFrozen = true
	broadcastToTeam(seekersTeam, "seekerFreeze", true)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Team == seekersTeam and p.Character then
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = 0 hum.JumpPower = 0 hum.JumpHeight = 0 end
		end
	end
end

local function unfreezeSeekers()
	seekerFrozen = false
	broadcastToTeam(seekersTeam, "seekerUnfreeze", true)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Team == seekersTeam and p.Character then
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = 16 hum.JumpPower = 50 hum.JumpHeight = 7.2 end
		end
	end
end

pingAllPlayers = function()
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
			local old = player.Character:FindFirstChild("PingHighlight")
			if old then old:Destroy() end
			local highlight = Instance.new("Highlight")
			highlight.Name = "PingHighlight"
			highlight.FillColor = (player.Team == hidersTeam) and Color3.new(0, 1, 0) or Color3.new(1, 0, 0)
			highlight.OutlineColor = Color3.new(1, 1, 1)
			highlight.FillTransparency = 0.5
			highlight.OutlineTransparency = 0
			highlight.Parent = player.Character
			Debris:AddItem(highlight, PING_DURATION)
		end
	end
	broadcast("notification", "PING! Player locations revealed!")
end

local function assignTeams()
	local allPlayers = Players:GetPlayers()
	local numPlayers = #allPlayers
	local numSeekers = math.clamp(math.floor(numPlayers / 4), 1, 3)
	local shuffled = {}
	for _, p in ipairs(allPlayers) do table.insert(shuffled, p) end
	for i = #shuffled, 2, -1 do
		local j = math.random(i)
		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
	end
	for i = 1, numSeekers do
		local p = shuffled[i]
		p.Team = seekersTeam
		seekerKills[p] = 0
	end
	for i = numSeekers + 1, #shuffled do
		shuffled[i].Team = hidersTeam
	end
end

local function setupPlayer(player)
	if player:GetAttribute("OutForRound") then return end
	if player.Team == seekersTeam then
		giveSeekerWeapon(player)
		if seekerFrozen then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = 0 hum.JumpPower = 0 hum.JumpHeight = 0 end
			gameEvent:FireClient(player, "seekerFreeze", true)
		end
	elseif player.Team == hidersTeam then
		clearTools(player)
		if player.Character and player.Character:FindFirstChild("Humanoid") then
			player.Character.Humanoid.MaxHealth = 120
			player.Character.Humanoid.Health = 120
		end
		local flashlight = TOOLS:FindFirstChild("Flashlight")
		if flashlight then
			local newFlashlight = flashlight:Clone()
			newFlashlight.Parent = player.Backpack
			if player.Character and player.Character:FindFirstChild("Humanoid") then
				player.Character.Humanoid:EquipTool(newFlashlight)
			end
			newFlashlight.Unequipped:Connect(function()
				task.wait(0.1)
				if newFlashlight.Parent == player.Backpack and player.Character and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0 then
					player.Character.Humanoid:EquipTool(newFlashlight)
				end
			end)
		end
	end
end

local function onPlayerDied(player, character)
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end
	local killerTag = humanoid:FindFirstChild("creator")
	local killer = killerTag and killerTag.Value
	if player.Team == hidersTeam then
		player:SetAttribute("OutForRound", true)
		broadcast("notification", player.Name .. " has been eliminated!")
		if #getAliveHiders() == 0 and not testingMode then
			endRound("Seekers Win! All hiders eliminated!")
		end
		player.Team = spectatorsTeam
	elseif player.Team == seekersTeam then
		if testingMode then
			player.Team = spectatorsTeam
		else
			task.delay(SEEKER_RESPAWN_TIME, function()
				if roundActive and player.Team == seekersTeam and not player:GetAttribute("OutForRound") then
					loadCharacter(player)
				end
			end)
		end
	end
end

local startVoting

startRound = function()
	roundActive   = true
	roundTime     = ROUND_DURATION
	timeSincePing = 0
	loadMap()
	if not testingMode then assignTeams() end
	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("OutForRound", false)
		loadCharacter(player)
	end
	task.wait(1)
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
	broadcast("mapAnnouncement", "Abandoned Camp")
	freezeSeekers()
	broadcastToTeam(seekersTeam, "infectionStart", SEEKER_FREEZE_TIME)
	broadcast("notification", "Seekers are being infected! Hiders, find your spots!")
	task.spawn(function()
		while roundActive and roundTime > 0 do
			local mins = math.floor(roundTime / 60)
			local secs = roundTime % 60
			broadcast("timer", string.format("Time: %d:%02d", mins, secs))
			if seekerFrozen and (ROUND_DURATION - roundTime) >= SEEKER_FREEZE_TIME then
				unfreezeSeekers()
				broadcastToTeam(seekersTeam, "infectionEnd", true)
				broadcast("notification", "Seekers unleashed! Find the hiders!")
			end
			timeSincePing = timeSincePing + 1
			if timeSincePing >= PING_INTERVAL then
				timeSincePing = 0
				pingAllPlayers()
			end
			task.wait(1)
			roundTime = roundTime - 1
			if #getAliveHiders() == 0 and not testingMode then
				endRound("Seekers Win! All hiders eliminated!")
				return
			end
		end
		if roundActive then
			endRound("Hiders Win! Time ran out!")
		end
	end)
end

startVoting = function()
	while #Players:GetPlayers() < MIN_PLAYERS do
		broadcast("timer", "Waiting for players...")
		task.wait(1)
	end
	votingActive = true
	currentVotes = {}
	voteCounts = {0, 0, 0, 0}
	local optionNames = {}
	for _, opt in ipairs(MAP_OPTIONS) do
		table.insert(optionNames, opt.name)
	end
	broadcast("votingStart", {options = optionNames, duration = VOTING_DURATION})
	print("[HiderSeeker] Voting started")
	for i = VOTING_DURATION, 1, -1 do
		if not votingActive then return end
		broadcast("votingTimer", i)
		task.wait(1)
	end
	votingActive = false
	local maxVotes = -1
	local winnerIndex = 1
	for i, count in ipairs(voteCounts) do
		if count > maxVotes then maxVotes = count winnerIndex = i end
	end
	if maxVotes <= 0 then winnerIndex = 1 end
	local winner = MAP_OPTIONS[winnerIndex]
	print("[HiderSeeker] Vote winner: " .. winner.name .. " (" .. maxVotes .. " votes)")
	if winner.isPlaceholder then
		broadcast("votingEnd", {winner = winner.name, restart = true})
		task.wait(3)
		startVoting()
	else
		broadcast("votingEnd", {winner = winner.name, restart = false})
		task.wait(2)
		loadMap()
		broadcast("cinematicStart", winner.name)
		print("[HiderSeeker] Cinematic started for: " .. winner.name)
		task.wait(CINEMATIC_DURATION)
		broadcast("cinematicEnd", true)
		print("[HiderSeeker] Cinematic ended, starting round")
		startRound()
	end
end

endRound = function(message)
	if not roundActive then return end
	roundActive = false
	if seekerFrozen then
		unfreezeSeekers()
		broadcastToTeam(seekersTeam, "infectionEnd", true)
	end

	-- Award coins to winners
	local isSeekerWin = message:match("Seekers Win")
	local isHiderWin = message:match("Hiders Win")
	local coinSystem = ServerScriptService:FindFirstChild("CoinSystem")
	if coinSystem then
		local awardEvent = coinSystem:FindFirstChild("AwardCoins")
		if awardEvent then
			for _, p in ipairs(Players:GetPlayers()) do
				if isHiderWin and p.Team == hidersTeam and not p:GetAttribute("OutForRound") then
					awardEvent:Fire(p, 10)  -- 10 coins for hider win
					broadcast("notification", p.Name .. " earned 10 coins!")
				elseif isSeekerWin and p.Team == seekersTeam then
					awardEvent:Fire(p, 25)  -- 25 coins for seeker win
					broadcast("notification", p.Name .. " earned 25 coins!")
				end
			end
		end
	end

	broadcast("roundEnd", message)
	print("[HiderSeeker] " .. message)
	task.wait(5)
	unloadMap()
	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("OutForRound", false)
		player.Team = spectatorsTeam
		seekerKills[player] = 0
		loadCharacter(player)
	end
	for i = INTERMISSION_TIME, 1, -1 do
		broadcast("timer", "Next vote in " .. i .. "...")
		task.wait(1)
	end
	startVoting()
end

local function onPlayerAdded(player)
	player:SetAttribute("OutForRound", false)
	player.Team = spectatorsTeam
	loadCharacter(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function() onPlayerDied(player, character) end)
		if roundActive or testingMode then
			task.wait(0.5)
			setupPlayer(player)
		end
	end)
end

for _, player in ipairs(Players:GetPlayers()) do onPlayerAdded(player) end
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	seekerKills[player] = nil
	if roundActive then
		if #getAliveHiders() == 0 then endRound("Seekers Win! All hiders eliminated!")
		elseif #getAliveSeekers() == 0 then endRound("Hiders Win! All seekers left!") end
	end
end)

mapVote.OnServerEvent:Connect(function(player, optionIndex)
	if not votingActive then return end
	if typeof(optionIndex) ~= "number" then return end
	if optionIndex < 1 or optionIndex > #MAP_OPTIONS then return end
	local oldVote = currentVotes[player]
	if oldVote then voteCounts[oldVote] = voteCounts[oldVote] - 1 end
	currentVotes[player] = optionIndex
	voteCounts[optionIndex] = voteCounts[optionIndex] + 1
	broadcast("votingUpdate", voteCounts)
end)

adminAction.OnServerEvent:Connect(function(player, action, arg, arg2)
	handleAdminAction(player, action, arg, arg2)
end)

task.wait(2)
if testingMode then
	broadcast("timer", "Testing Mode - use admin menu")
	broadcast("notification", "Testing mode is ON. Use the admin menu to switch teams and start rounds.")
else
	startVoting()
end
