-- MapBoundary: prevents players from leaving the abandoned camp map.
-- If a player steps outside the map bounds, they are pushed back inside.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

-- Map bounds (must match the Grass ground part in Workspace.Abandoned Camp Map)
-- Map is raised 500 studs above the baseplate
local BOUNDS = {
	MinX = -344,
	MaxX = 406,
	MinZ = -125,
	MaxZ = 525,
	MinY = 490,  -- safety net: if player falls below map, teleport them back up
}

-- How far inside the border to push the player back when they cross it
local BUFFER = 6

local function clampToBounds(position)
	local x = position.X
	local z = position.Z
	local outX = nil
	local outZ = nil

	if x < BOUNDS.MinX then
		outX = BOUNDS.MinX + BUFFER
	elseif x > BOUNDS.MaxX then
		outX = BOUNDS.MaxX - BUFFER
	end

	if z < BOUNDS.MinZ then
		outZ = BOUNDS.MinZ + BUFFER
	elseif z > BOUNDS.MaxZ then
		outZ = BOUNDS.MaxZ - BUFFER
	end

	return outX, outZ
end

RunService.Heartbeat:Connect(function()
	-- Only enforce bounds when the map is loaded
	if not workspace:FindFirstChild("Abandoned Camp Map") then return end

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			local hrp = character:FindFirstChild("HumanoidRootPart")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if hrp and humanoid and humanoid.Health > 0 then
				-- Safety net: if player falls below the map, teleport them back up
				if hrp.Position.Y < BOUNDS.MinY then
					hrp.CFrame = CFrame.new(31, 505, 200)
					hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
				else
					local newX, newZ = clampToBounds(hrp.Position)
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
