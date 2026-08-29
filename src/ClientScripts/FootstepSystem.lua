-- FootstepSystem: Play footstep sounds based on team and movement
-- Seekers: loud footsteps (hiders can hear them coming)
-- Hiders: quiet footsteps (unless sprinting)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local character = script.Parent
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

-- Wait for team
local attempts = 0
while not player.Team and attempts < 100 do
	task.wait(0.1)
	attempts = attempts + 1
end

local isHider = player.Team and player.Team.Name == "Hiders"
local isSeeker = player.Team and player.Team.Name == "Seekers"

-- Footstep sound IDs
local FOOTSTEP_SOUNDS = {
	"rbxassetid://911290",
	"rbxassetid://911286",
	"rbxassetid://911292",
	"rbxassetid://911295",
}

-- Volume config
local SEEKER_VOLUME = 0.8
local HIDER_WALK_VOLUME = 0.15
local HIDER_SPRINT_VOLUME = 0.4
local HIDER_CROUCH_VOLUME = 0.05

-- Create sound
local footstepSound = Instance.new("Sound")
footstepSound.Name = "FootstepSound"
footstepSound.Volume = 0.3
footstepSound.Parent = rootPart

-- Step tracking
local lastStepTime = 0
local lastPosition = rootPart.Position

local function getStepInterval(speed)
	-- Faster movement = shorter interval between steps
	if speed > 24 then return 0.28 end  -- sprint
	elseif speed > 8 then return 0.45 end  -- walk
	else return 0.8 end  -- slow/crouch
end

local function getVolume()
	if isSeeker then
		return SEEKER_VOLUME
	elseif isHider then
		local speed = humanoid.WalkSpeed
		if speed <= 8 then return HIDER_CROUCH_VOLUME
		elseif speed >= 24 then return HIDER_SPRINT_VOLUME
		else return HIDER_WALK_VOLUME
		end
	end
	return 0.3
end

RunService.Heartbeat:Connect(function(dt)
	if humanoid.Health <= 0 then return end
	
	-- Check if moving
	local currentPos = rootPart.Position
	local moved = (currentPos - lastPosition).Magnitude
	lastPosition = currentPos
	
	if moved < 0.1 then return end  -- not moving
	
	local speed = humanoid.WalkSpeed
	local interval = getStepInterval(speed)
	
	if os.clock() - lastStepTime >= interval then
		lastStepTime = os.clock()
		-- Pick random footstep sound
		local soundId = FOOTSTEP_SOUNDS[math.random(1, #FOOTSTEP_SOUNDS)]
		footstepSound.SoundId = soundId
		footstepSound.Volume = getVolume()
		footstepSound:Play()
	end
end)

print("[FootstepSystem] Initialized for " .. (isHider and "Hider" or isSeeker and "Seeker" or "Unknown"))
