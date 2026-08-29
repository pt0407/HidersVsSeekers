--[[
	HiderAnimations
	Replaces default character animations for players on the Hiders team.
	Seekers keep ACS default animations.

	Damage states:
	  0 hits: Healthy (can crouch with C/Ctrl)
	  1 hit:  Hurt / limping (0.85x speed, no crouch)
	  2 hits: Crawling (0.60x speed)
	  3 hits: Dead (handled by RoundManager)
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

----------------------------------------------------------------
-- Animation sets per damage state
-- State 0: Healthy (can crouch)
-- State 1: Hurt / limping (1 hit, no crouch)
-- State 2: Crawling (2 hits)
----------------------------------------------------------------

local ANIM_SETS = {
	[0] = {
		idle = "rbxassetid://109343388598505",
		walk = "rbxassetid://109343388598505",
		run  = "rbxassetid://107663238135799",
		jump = "rbxassetid://111005924987712",
		fall = "rbxassetid://77901292278178",
		climb = "rbxassetid://75652346887362",
	},
	[1] = {
		idle = "rbxassetid://99328719922084",
		walk = "rbxassetid://132318470325970",
		run  = "rbxassetid://132318470325970",
		jump = "rbxassetid://111005924987712",
		fall = "rbxassetid://77901292278178",
		climb = "rbxassetid://75652346887362",
	},
	[2] = {
		idle = "rbxassetid://122449000439662",
		walk = "rbxassetid://122449000439662",
		run  = "rbxassetid://122449000439662",
		jump = "rbxassetid://111005924987712",
		fall = "rbxassetid://77901292278178",
		climb = "rbxassetid://75652346887362",
	},
}

-- Crouch animations (healthy state only)
local CROUCH_ANIMS = {
	idle = "rbxassetid://73119769352462",
	walk = "rbxassetid://87113026166958",
}

----------------------------------------------------------------
-- Speed config per state
----------------------------------------------------------------
local SPEEDS = {
	[0] = { walk = 16, sprint = 32, crouch = 8 },
	[1] = { walk = 13.6, sprint = 27.2 },  -- 0.85x
	[2] = { walk = 9.6,  sprint = 19.2  },  -- 0.60x
}

----------------------------------------------------------------
-- Apply an animation set to the Animate script
----------------------------------------------------------------
local function applyAnimSet(animSet)
	for category, animId in pairs(animSet) do
		local config = animate:FindFirstChild(category)
		if config then
			for _, child in ipairs(config:GetChildren()) do
				if child:IsA("Animation") then child:Destroy() end
			end
			local anim = Instance.new("Animation")
			anim.Name = category
			anim.AnimationId = animId
			anim.Parent = config
		end
	end
	-- Restart Animate so it picks up new IDs
	animate.Disabled = true
	task.wait(0.05)
	animate.Disabled = false
end

----------------------------------------------------------------
-- State management
----------------------------------------------------------------
local UserInputService = game:GetService("UserInputService")
local humanoid = character:WaitForChild("Humanoid")

local hitCount = 0
local isCrouching = false
local isSprinting = false
local currentSpeed = SPEEDS[0].walk

local function getTargetSpeed()
	local stateSpeeds = SPEEDS[hitCount] or SPEEDS[0]
	if hitCount == 0 and isCrouching then
		return stateSpeeds.crouch
	elseif isSprinting then
		return stateSpeeds.sprint
	else
		return stateSpeeds.walk
	end
end

local function updateSpeed()
	currentSpeed = getTargetSpeed()
	humanoid.WalkSpeed = currentSpeed
end

local function applyState()
	if hitCount >= 2 then
		-- Crawling state
		isCrouching = false
		applyAnimSet(ANIM_SETS[2])
	elseif hitCount == 1 then
		-- Hurt state — no crouching allowed
		isCrouching = false
		applyAnimSet(ANIM_SETS[1])
	else
		-- Healthy state
		if isCrouching then
			-- Merge crouch anims into the healthy set
			local crouchSet = {}
			for k, v in pairs(ANIM_SETS[0]) do crouchSet[k] = v end
			crouchSet.idle = CROUCH_ANIMS.idle
			crouchSet.walk = CROUCH_ANIMS.walk
			crouchSet.run = CROUCH_ANIMS.walk
			applyAnimSet(crouchSet)
		else
			applyAnimSet(ANIM_SETS[0])
		end
	end
	updateSpeed()
end

-- Initial state
applyAnimSet(ANIM_SETS[0])
updateSpeed()

----------------------------------------------------------------
-- Crouch toggle (C key, only when healthy)
----------------------------------------------------------------
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl then
		if hitCount > 0 then return end  -- can't crouch when hurt
		isCrouching = not isCrouching
		applyState()
	end
end)

----------------------------------------------------------------
-- Sprint + speed update loop
----------------------------------------------------------------
local conn = RunService.Heartbeat:Connect(function()
	if not humanoid or humanoid.Health <= 0 then return end
	local wasSprinting = isSprinting
	isSprinting = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	if isSprinting ~= wasSprinting or humanoid.WalkSpeed ~= getTargetSpeed() then
		updateSpeed()
	end
end)

----------------------------------------------------------------
-- Damage detection — count hits via HealthChanged
-- Each gunshot does ~35-40 damage, so we track distinct damage events
----------------------------------------------------------------
local lastHealth = humanoid.Health

humanoid.HealthChanged:Connect(function(newHealth)
	if newHealth < lastHealth then
		hitCount = hitCount + 1
		applyState()
	end
	lastHealth = newHealth
end)

----------------------------------------------------------------
-- Cleanup
----------------------------------------------------------------
character.AncestryChanged:Connect(function(_, newParent)
	if not newParent or not newParent:IsDescendantOf(game) then
		if conn then conn:Disconnect() end
	end
end)
