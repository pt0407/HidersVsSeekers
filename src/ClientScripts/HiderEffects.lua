-- HiderEffects: Client-side effects for hiders
-- - Damage vignette (red screen edge, intensifies per hit)
-- - Low health audio filter (muffled hearing at 2 hits)
-- - Heartbeat (after 1 hit, faster when seeker near)
-- - Kill cam (camera replay when hider dies)
-- - Gunshot echo (reveals seeker position)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gameEvent = ReplicatedStorage:WaitForChild("GameEvent")

----------------------------------------------------------------
-- Damage Vignette
----------------------------------------------------------------
local vignetteGui = Instance.new("ScreenGui")
vignetteGui.Name = "DamageVignette"
vignetteGui.ResetOnSpawn = false
vignetteGui.IgnoreGuiInset = true
vignetteGui.Parent = playerGui

local vignetteImage = Instance.new("ImageLabel")
vignetteImage.Size = UDim2.new(1, 0, 1, 0)
vignetteImage.Position = UDim2.new(0, 0, 0, 0)
vignetteImage.BackgroundTransparency = 1
vignetteImage.Image = "rbxassetid://2965684999" -- red vignette
vignetteImage.ImageTransparency = 1
vignetteImage.ScaleType = Enum.ScaleType.Stretch
vignetteImage.Parent = vignetteGui

local function setVignetteIntensity(hitCount)
	-- hitCount 0 = invisible, 1 = 0.5 transparency, 2 = 0.15 transparency
	local transparency = 1
	if hitCount == 1 then
		transparency = 0.5
	elseif hitCount >= 2 then
		transparency = 0.15
	end
	TweenService:Create(vignetteImage, TweenInfo.new(0.5), {
		ImageTransparency = transparency,
	}):Play()
end

----------------------------------------------------------------
-- Low Health Audio Filter
----------------------------------------------------------------
local function setupAudioFilter(hitCount)
	-- At 2 hits, muffle the audio
	local eq = SoundService:FindFirstChild("HealthEQ")
	if not eq then
		eq = Instance.new("EqualizerSoundEffect")
		eq.Name = "HealthEQ"
		eq.Parent = SoundService
	end
	if hitCount >= 2 then
		eq.MidGain = -15
		eq.HighGain = -10
		eq.LowGain = 5
	else
		eq.MidGain = 0
		eq.HighGain = 0
		eq.LowGain = 0
	end
end

----------------------------------------------------------------
-- Heartbeat System
----------------------------------------------------------------
local heartbeatSound = Instance.new("Sound")
heartbeatSound.Name = "Heartbeat"
heartbeatSound.SoundId = "rbxassetid://1049310222"
heartbeatSound.Volume = 0.6
heartbeatSound.Looped = false
heartbeatSound.Parent = playerGui

local heartbeatPlaying = false
local lastHeartbeat = 0

local function playHeartbeat(interval)
	if os.clock() - lastHeartbeat < interval then return end
	lastHeartbeat = os.clock()
	heartbeatSound:Play()
end

----------------------------------------------------------------
-- Gunshot Echo
----------------------------------------------------------------
local echoSound = Instance.new("Sound")
echoSound.Name = "GunshotEcho"
echoSound.SoundId = "rbxassetid://138084050" -- distant gunshot/echo
echoSound.Volume = 0.3
echoSound.Parent = Workspace

local atirarEvent = ReplicatedStorage:FindFirstChild("ACS_Engine")
	and ReplicatedStorage.ACS_Engine:FindFirstChild("Events")
	and ReplicatedStorage.ACS_Engine.Events:FindFirstChild("Atirar")

if atirarEvent then
	atirarEvent.OnClientEvent:Connect(function()
		-- Only play echo for hiders (not the shooter)
		if player.Team and player.Team.Name == "Hiders" then
			-- Find nearest seeker position for 3D audio
			local char = player.Character
			if not char then return end
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			
			local nearestSeekerDist = math.huge
			for _, p in ipairs(Players:GetPlayers()) do
				if p.Team and p.Team.Name == "Seekers" and p.Character then
					local sHrp = p.Character:FindFirstChild("HumanoidRootPart")
					if sHrp then
						local dist = (sHrp.Position - hrp.Position).Magnitude
						if dist < nearestSeekerDist then
							nearestSeekerDist = dist
						end
					end
				end
			end
			
			-- Volume based on distance (closer = louder)
			if nearestSeekerDist < 200 then
				echoSound.Volume = math.clamp(1 - (nearestSeekerDist / 200), 0.1, 0.6)
				echoSound:Play()
			end
		end
	end)
end

----------------------------------------------------------------
-- Kill Cam
----------------------------------------------------------------
local killCamActive = false

local function startKillCam(killerChar)
	if not killerChar then return end
	local killerHrp = killerChar:FindFirstChild("HumanoidRootPart")
	if not killerHrp then return end
	
	local camera = Workspace.CurrentCamera
	killCamActive = true
	
	-- Store original camera type
	local origType = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
	
	-- Position camera behind and above the killer
	local startPos = killerHrp.Position + killerHrp.CFrame.LookVector * -8 + Vector3.new(0, 5, 0)
	camera.CFrame = CFrame.new(startPos, killerHrp.Position)
	
	task.wait(2)
	
	camera.CameraType = origType
	killCamActive = false
end

----------------------------------------------------------------
-- Main loop: track hider state
----------------------------------------------------------------
local hitCount = 0
local lastHealth = 100

local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")
	hitCount = 0
	lastHealth = humanoid.Health
	setVignetteIntensity(0)
	setupAudioFilter(0)
	
	-- Track health changes for hit count
	humanoid.HealthChanged:Connect(function(newHealth)
		if newHealth < lastHealth then
			hitCount = hitCount + 1
			setVignetteIntensity(hitCount)
			setupAudioFilter(hitCount)
		end
		lastHealth = newHealth
	end)
	
	-- Death detection for kill cam
	humanoid.Died:Connect(function()
		if player.Team and player.Team.Name == "Hiders" then
			-- Find the killer (look for creator tag)
			local creator = humanoid:FindFirstChild("creator")
			if creator and creator.Value and creator.Value.Character then
				startKillCam(creator.Value.Character)
			end
		end
	end)
end

if player.Character then
	onCharacterAdded(player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)

----------------------------------------------------------------
-- Heartbeat loop
----------------------------------------------------------------
RunService.Heartbeat:Connect(function()
	if not player.Character then return end
	local humanoid = player.Character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	
	if player.Team and player.Team.Name == "Hiders" and hitCount >= 1 then
		-- Find nearest seeker
		local hrp = player.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		
		local nearestDist = math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Team and p.Team.Name == "Seekers" and p.Character then
				local sHrp = p.Character:FindFirstChild("HumanoidRootPart")
				if sHrp then
					local dist = (sHrp.Position - hrp.Position).Magnitude
					if dist < nearestDist then nearestDist = dist end
				end
			end
		end
		
		-- Heartbeat interval based on seeker proximity
		-- <20 studs = 0.4s (fast), 50 studs = 1.0s, 100+ = 2.0s (slow)
		if nearestDist < 100 then
			local interval = math.clamp(0.4 + (nearestDist / 100) * 1.6, 0.4, 2.0)
			playHeartbeat(interval)
		end
	end
end)

print("[HiderEffects] Initialized")
