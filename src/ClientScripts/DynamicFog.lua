--[[
	DynamicFog - Per-player fog that changes as the player moves.

	Base visibility is very limited (dark, misty night).
	Getting near a campfire (bonfire) slightly extends it.
	Equipping a torch or seeker gun flashlight extends it more.
	Firing a gun briefly illuminates the area (muzzle flash).

	Fog color is dark grey to blend with the night atmosphere.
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
local BASE_VISIBILITY    = 25   -- how far a player can see with no torch and no campfire nearby
local TORCH_BOOST        = 35   -- extra visibility when a torch is equipped
local GUN_LIGHT_BOOST    = 50   -- extra visibility when a seeker's gun flashlight is equipped
local CAMPFIRE_RANGE     = 50   -- how close to a campfire before it starts helping
local CAMPFIRE_MAX_BOOST = 40   -- max boost when standing right next to a campfire
local MUZZLE_FLASH_BOOST = 80   -- temporary visibility boost when a gun is fired
local MUZZLE_FLASH_TIME  = 0.4  -- how long the muzzle flash boost lasts (seconds)
local MAX_VISIBILITY     = 200  -- hard cap so the fog never fully disappears
local SMOOTH_SPEED       = 8    -- how quickly the fog distance adjusts (higher = snappier)

local currentFogEnd = BASE_VISIBILITY
local fogActive     = false
local connection    = nil
local cachedCampfires = {}
local muzzleFlashUntil = 0  -- timestamp until which muzzle flash boost is active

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
			if name:match("torch") or name:match("flashlight") then
				return true, "torch"
			end
			-- Seeker guns have a built-in flashlight (SpotLight named SeekerFlashlight on the Head)
			local head = character:FindFirstChild("Head")
			if head and head:FindFirstChild("SeekerFlashlight") then
				return true, "gun"
			end
		end
	end
	-- Also check for SeekerFlashlight on head even without a tool
	local head = character:FindFirstChild("Head")
	if head and head:FindFirstChild("SeekerFlashlight") then
		return true, "gun"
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
				visibility = math.max(visibility, BASE_VISIBILITY + boost)
			end
		end

		-- Muzzle flash temporary boost
		if os.clock() < muzzleFlashUntil then
			visibility = visibility + MUZZLE_FLASH_BOOST
		end

		visibility = math.min(visibility, MAX_VISIBILITY)

		-- Smoothly interpolate toward the target so the fog doesn't snap
		local lerpFactor = math.min(1, SMOOTH_SPEED * dt)
		currentFogEnd = currentFogEnd + (visibility - currentFogEnd) * lerpFactor

		Lighting.FogEnd = currentFogEnd
		Lighting.FogStart = currentFogEnd * 0.2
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
-- Muzzle flash detection (ACS fires Atirar event on each shot)
----------------------------------------------------------------

local atirarEvent = ReplicatedStorage:FindFirstChild("ACS_Engine")
	and ReplicatedStorage.ACS_Engine:FindFirstChild("Events")
	and ReplicatedStorage.ACS_Engine.Events:FindFirstChild("Atirar")

if atirarEvent then
	atirarEvent.OnClientEvent:Connect(function()
		-- Gunshots briefly illuminate the area for the shooter
		muzzleFlashUntil = os.clock() + MUZZLE_FLASH_TIME
	end)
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
