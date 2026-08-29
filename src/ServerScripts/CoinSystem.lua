-- CoinSystem: Manages player coins and skin purchases via DataStore
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local coinStore = DataStoreService:GetDataStore("HiderSeeker_Coins")
local skinStore = DataStoreService:GetDataStore("HiderSeeker_Skins")

local coinEvent = ReplicatedStorage:WaitForChild("CoinEvent")
local coinQuery = ReplicatedStorage:WaitForChild("CoinQuery")
local skinEvent = ReplicatedStorage:WaitForChild("SkinEvent")
local skinQuery = ReplicatedStorage:WaitForChild("SkinQuery")
local skinConfig = require(ReplicatedStorage:WaitForChild("SkinConfig"))

-- In-memory cache (player -> data)
local coinCache = {}
local skinCache = {}

local function loadPlayer(player)
	local key = "player_" .. player.UserId
	
	local coins = 0
	local ok1, result = pcall(function() return coinStore:GetAsync(key) end)
	if ok1 and result then coins = result end
	coinCache[player] = coins
	
	local skin = skinConfig.DefaultSkin
	local ok2, result2 = pcall(function() return skinStore:GetAsync(key) end)
	if ok2 and result2 then skin = result2 end
	skinCache[player] = skin
	
	-- Send to client
	coinEvent:FireClient(player, "update", coins)
	skinEvent:FireClient(player, "update", skin)
end

local function savePlayer(player)
	local key = "player_" .. player.UserId
	if coinCache[player] then
		pcall(function() coinStore:SetAsync(key, coinCache[player]) end)
	end
	if skinCache[player] then
		pcall(function() skinStore:SetAsync(key, skinCache[player]) end)
	end
	coinCache[player] = nil
	skinCache[player] = nil
end

local function awardCoins(player, amount)
	if not coinCache[player] then return end
	coinCache[player] = coinCache[player] + amount
	coinEvent:FireClient(player, "update", coinCache[player])
end

-- Expose awardCoins via BindableEvent for RoundManager
local awardEvent = Instance.new("BindableEvent")
awardEvent.Name = "AwardCoins"
awardEvent.Parent = script
awardEvent.Event:Connect(function(player, amount)
	awardCoins(player, amount)
end)

-- Handle coin query
coinQuery.OnServerInvoke = function(player)
	return coinCache[player] or 0
end

-- Handle skin query
skinQuery.OnServerInvoke = function(player)
	return skinCache[player] or skinConfig.DefaultSkin
end

-- Handle skin purchase/equip
skinEvent.OnServerEvent:Connect(function(player, action, skinName)
	if action == "equip" then
		local skin = skinConfig.Skins[skinName]
		if not skin then return end
		
		if skin.cost == 0 then
			-- Free skin, just equip
			skinCache[player] = skinName
			skinEvent:FireClient(player, "update", skinName)
		elseif skin.cost > 0 then
			-- Check if player already owns it
			if skinCache[player] == skinName then return end
			-- Check if player has enough coins
			if coinCache[player] and coinCache[player] >= skin.cost then
				coinCache[player] = coinCache[player] - skin.cost
				skinCache[player] = skinName
				coinEvent:FireClient(player, "update", coinCache[player])
				skinEvent:FireClient(player, "update", skinName)
				skinEvent:FireClient(player, "purchased", skinName)
			else
				skinEvent:FireClient(player, "error", "Not enough coins")
			end
		end
	end
end)

-- Player connections
Players.PlayerAdded:Connect(function(player)
	loadPlayer(player)
end)

Players.PlayerRemoving:Connect(function(player)
	savePlayer(player)
end)

-- Load existing players
for _, player in ipairs(Players:GetPlayers()) do
	loadPlayer(player)
end

-- Auto-save every 60 seconds
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			local key = "player_" .. player.UserId
			if coinCache[player] then
				pcall(function() coinStore:SetAsync(key, coinCache[player]) end)
			end
			if skinCache[player] then
				pcall(function() skinStore:SetAsync(key, skinCache[player]) end)
			end
		end
	end
end)

print("[CoinSystem] Initialized")
