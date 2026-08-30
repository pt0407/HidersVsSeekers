--[[
	DynamicFog - Per-player fog that changes as the player moves.
	
	Base visibility is limited. Getting near a campfire (bonfire) extends it.
	Equipping a torch also extends it. Both effects stack.
	
	This script only runs while the Abandoned Camp map is loaded.
	Lighting changes on the client are local to that client, so each player
	gets their own fog distance without affecting anyone else.
]]

local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local Lighting        = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace       = game:GetService("Workspace")

local gameEvent = ReplicatedStorage:WaitForChild("GameEvent")

-- Fog configuration (values in studs)
local BASE_VISIBILITY    = 35   -- how far a player can see with no torch and no campfire nearby
local TORCH_BOOST        = 50   -- extra visibility when a torch is equipped
local GUN_LIGHT_BOOST    = 60   -- extra visibility when a seeker's gun flashlight is equipped
local CAMPFIRE_RANGE     = 80   -- how close to a campfire before it starts helping
local CAMPFIRE_MAX_BOOST = 80   -- max boost when standing right next to a campfire
local MAX_VISIBILITY     = 250  -- hard cap so the fog never fully disappears
local SMOOTH_SPEED       = 6    -- how quickly the fog distance adjusts (higher = snappier)

local currentFogEnd = BASE_VISIBILITY
local fogActive     = false
local connection    = nil
local cachedCampfires = {}

----------------------------------------------------------------
-- Helpers
----------------------------------------------------------------

local function findCampfires()
	local mapFolder = Workspace:FindFirstChild("Abandoned Camp Map")
	if not mapFolder then return {} end
	local campfires = {}
	for _, child in ipairs(mapFolder:GetChildren()) do
		if child:IsA("Model") and child.Name:match("Bonfire") then
			table.insert(campfires, child:GetPivot().Position)
		end
	end
	return campfires
end

local function hasTorchEquipped(character)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			local name = child.Name:lower()
			if name:match("torch") then
				return true, "torch"
			end
			-- Seeker guns have a built-in flashlight (SpotLight named SeekerFlashlight on the Handle)
			local handle = child:FindFirstChild("Handle")
			if handle and handle:FindFirstChild("SeekerFlashlight") then
				return true, "gun"
			end
		end
	end
	return false, nil
end

----------------------------------------------------------------
-- Fog loop
----------------------------------------------------------------

local function startFog()
	if connection then return end
	cachedCampfires = findCampfires()
	currentFogEnd = BASE_VISIBILITY
	connection = RunService.Heartbeat:Connect(function(dt)
		if not fogActive then return end

		local player = Players.LocalPlayer
		if not player or not player.Character then return end

		local hrp = player.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local playerPos = hrp.Position
		local hasLight, lightType = hasTorchEquipped(player.Character)

		-- Start from base visibility, add light boost if equipped
		local visibility = BASE_VISIBILITY
		if hasLight then
			if lightType == "gun" then
				visibility = visibility + GUN_LIGHT_BOOST
			else
				visibility = visibility + TORCH_BOOST
			end
		end

		-- Check proximity to each campfire (flat distance, ignore height)
		for _, campfirePos in ipairs(cachedCampfires) do
			local flatDist = (Vector3.new(campfirePos.X, playerPos.Y, campfirePos.Z) - playerPos).Magnitude
			if flatDist < CAMPFIRE_RANGE then
				local boost = (CAMPFIRE_RANGE - flatDist) / CAMPFIRE_RANGE * CAMPFIRE_MAX_BOOST
				local lightBonus = hasLight and (lightType == "gun" and GUN_LIGHT_BOOST or TORCH_BOOST) or 0
				visibility = math.max(visibility, BASE_VISIBILITY + boost + lightBonus)
			end
		end

		visibility = math.min(visibility, MAX_VISIBILITY)

		-- Smoothly interpolate toward the target so the fog doesn't snap
		local lerpFactor = math.min(1, SMOOTH_SPEED * dt)
		currentFogEnd = currentFogEnd + (visibility - currentFogEnd) * lerpFactor

		Lighting.FogEnd = currentFogEnd
		Lighting.FogStart = currentFogEnd * 0.25
	end)
end

local function stopFog()
	fogActive = false
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

----------------------------------------------------------------
-- Event wiring
----------------------------------------------------------------

gameEvent.OnClientEvent:Connect(function(event, data)
	if event == "mapLoaded" then
		fogActive = true
		startFog()
	elseif event == "mapUnloaded" then
		stopFog()
	end
end)

-- If the player joins mid-round and the map is already loaded, start the fog
local player = Players.LocalPlayer
if player then
	player.CharacterAdded:Connect(function()
		-- Character respawned; fog loop will pick up the new character automatically
	end)
end

task.wait(2)
if Workspace:FindFirstChild("Abandoned Camp Map") then
	fogActive = true
	startFog()
end
