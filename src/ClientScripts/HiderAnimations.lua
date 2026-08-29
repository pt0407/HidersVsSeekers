--[[
	HiderAnimations
	Replaces default character animations for players on the Hiders team.
	Seekers keep ACS default animations.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local character = script.Parent

-- Wait for team assignment (up to 10 seconds)
local attempts = 0
while not player.Team and attempts < 100 do
	task.wait(0.1)
	attempts = attempts + 1
end

-- Only apply custom animations for hiders
if not player.Team or player.Team.Name ~= "Hiders" then
	return
end

-- Disable ACS_Client for hiders — they have no weapons and ACS
-- stance/crouch animations interfere with hider animations.
local acsClient = character:FindFirstChild("ACS_Client")
if acsClient then
	-- Disable the ACS_Framework LocalScript (main ACS client logic)
	local framework = acsClient:FindFirstChild("ACS_Framework")
	if framework and framework:IsA("LocalScript") then
		framework.Disabled = true
	end
	-- Disable MedSys scripts too
	local medFx = acsClient:FindFirstChild("MedSys_FX")
	if medFx and medFx:IsA("LocalScript") then medFx.Disabled = true end
	local medClient = acsClient:FindFirstChild("MedSys_Client")
	if medClient and medClient:IsA("BaseScript") then medClient.Disabled = true end
end

-- Wait for the default Animate script
local animate = character:WaitForChild("Animate", 10)
if not animate then return end

-- Custom animation IDs (hiders only)
local ANIMATIONS = {
	idle = "rbxassetid://75652346887362",
	walk = "rbxassetid://75652346887362",
	run  = "rbxassetid://107663238135799",
	jump = "rbxassetid://111005924987712",
	fall = "rbxassetid://77901292278178",
}

-- The default R6 Animate script looks for Animation instances inside
-- config children (StringValue/Folder named "walk", "run", etc).
-- It does NOT read StringValue.Value. We need to create Animation
-- instances inside the config children.
for category, animId in pairs(ANIMATIONS) do
	local config = animate:FindFirstChild(category)
	if config then
		-- Clear existing Animation children
		for _, child in ipairs(config:GetChildren()) do
			if child:IsA("Animation") then
				child:Destroy()
			end
		end
		-- Create new Animation instance with our ID
		local anim = Instance.new("Animation")
		anim.Name = category
		anim.AnimationId = animId
		anim.Parent = config
	end
end

-- Restart the Animate script so it picks up the new Animation instances
animate.Disabled = true
task.wait(0.1)
animate.Disabled = false

----------------------------------------------------------------
-- Sprint system (ACS is disabled for hiders, so we handle sprint here)
----------------------------------------------------------------
local UserInputService = game:GetService("UserInputService")
local humanoid = character:WaitForChild("Humanoid")

local SPRINT_SPEED = 32
local WALK_SPEED   = 16

humanoid.WalkSpeed = WALK_SPEED

local isSprinting = false
local sprintConn = nil

local function updateSprint()
	if not humanoid or humanoid.Health <= 0 then return end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
		if not isSprinting then
			isSprinting = true
			humanoid.WalkSpeed = SPRINT_SPEED
		end
	else
		if isSprinting then
			isSprinting = false
			humanoid.WalkSpeed = WALK_SPEED
		end
	end
end

sprintConn = RunService.Heartbeat:Connect(updateSprint)

-- Clean up when character is removed
character.AncestryChanged:Connect(function(_, newParent)
	if not newParent or not newParent:IsDescendantOf(game) then
		if sprintConn then sprintConn:Disconnect() end
	end
end)
