-- MapBoundary: prevents players from leaving the map.
-- Supports multiple maps: AbandonedCamp and PoliceStation.
-- If a player steps outside the map bounds, they are pushed back inside.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

-- Map bounds for each map (must match the ground/map dimensions)
local MAP_BOUNDS = {
	AbandonedCamp = {
		mapName = "Abandoned Camp Map",
		MinX = -344,
		MaxX = 406,
		MinZ = -125,
		MaxZ = 525,
		MinY = 490,  -- safety net: if player falls below map, teleport them back up
		safePos = Vector3.new(31, 505, 200),
	},
	PoliceStation = {
		mapName = "County Jail",  -- matches the renamed model in Police Station Map folder
		MinX = -210,
		MaxX = 25,
		MinZ = 380,
		MaxZ = 575,
		MinY = -10,  -- jail is at ground level, safety net below floor
		safePos = Vector3.new(-92, 5, 477),  -- center of jail interior
	},
}

-- How far inside the border to push the player back when they cross it
local BUFFER = 6

local function clampToBounds(position, bounds)
	local x = position.X
	local z = position.Z
	local outX = nil
	local outZ = nil

	if x < bounds.MinX then
		outX = bounds.MinX + BUFFER
	elseif x > bounds.MaxX then
		outX = bounds.MaxX - BUFFER
	end

	if z < bounds.MinZ then
		outZ = bounds.MinZ + BUFFER
	elseif z > bounds.MaxZ then
		outZ = bounds.MaxZ - BUFFER
	end

	return outX, outZ
end

-- Find which map is currently active
local function getActiveBounds()
	for _, bounds in pairs(MAP_BOUNDS) do
		if workspace:FindFirstChild(bounds.mapName) then
			return bounds
		end
	end
	return nil
end

RunService.Heartbeat:Connect(function()
	-- Only enforce bounds when a map is loaded
	local bounds = getActiveBounds()
	if not bounds then return end

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			local hrp = character:FindFirstChild("HumanoidRootPart")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if hrp and humanoid and humanoid.Health > 0 then
				-- Safety net: if player falls below the map, teleport them back up
				if hrp.Position.Y < bounds.MinY then
					hrp.CFrame = CFrame.new(bounds.safePos)
					hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
				else
					local newX, newZ = clampToBounds(hrp.Position, bounds)
					if newX or newZ then
						-- Preserve the player's Y position and velocity direction, just snap them back inside
						local pos = Vector3.new(newX or hrp.Position.X, hrp.Position.Y, newZ or hrp.Position.Z)
						hrp.CFrame = CFrame.new(pos, pos + hrp.CFrame.LookVector)
						-- Cancel outward momentum so they don't immediately slip back out
						hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
					end
				end
			end
		end
	end
end)
