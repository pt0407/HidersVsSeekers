     1→--[[
     2→	RoundManager - Hider/Seeker Game
     3→	---------------------------------
     4→	- Rounds last 1 minute 45 seconds (105s)
     5→	- Every 30 seconds all alive players are pinged (highlight through walls)
     6→	- Seekers: forced gun equip, upgrade weapon on each kill
     7→	- Hiders: custom animations, eliminated on death (out for the round)
     8→	- Seekers win by eliminating all hiders; Hiders win by surviving the timer
     9→]]
    10→
    11→local Players           = game:GetService("Players")
    12→local ServerStorage     = game:GetService("ServerStorage")
    13→local ReplicatedStorage = game:GetService("ReplicatedStorage")
    14→local Teams             = game:GetService("Teams")
    15→local Debris            = game:GetService("Debris")
    16→local Lighting          = game:GetService("Lighting")
    17→
    18→-- References
    19→local TOOLS          = ServerStorage:WaitForChild("TOOLS")
    20→local Maps           = ServerStorage:WaitForChild("Maps")
    21→local abandonedCamp  = Maps:WaitForChild("AbandonedCamp")
    22→local hidersTeam     = Teams:WaitForChild("Hiders")
    23→local seekersTeam    = Teams:WaitForChild("Seekers")
    24→local spectatorsTeam = Teams:WaitForChild("Spectators")
    25→local gameEvent      = ReplicatedStorage:WaitForChild("GameEvent")
    26→local adminAction    = ReplicatedStorage:WaitForChild("AdminAction")
    27→local mapVote        = ReplicatedStorage:WaitForChild("MapVote")
    28→
    29→-- Weapon for seekers (fixed, no upgrading)
    30→local SEEKER_WEAPON = "USP"
    31→
    32→-- Config
    33→local ROUND_DURATION      = 105   -- 1m45s
    34→local PING_INTERVAL       = 30    -- ping every 30s
    35→local PING_DURATION       = 3     -- highlight lasts 3s
    36→local INTERMISSION_TIME   = 10    -- seconds between rounds
    37→local SEEKER_RESPAWN_TIME = 3     -- seeker respawn delay
    38→local MIN_PLAYERS         = 2     -- minimum to start a round
    39→
    40→-- Admins (by username)
    41→local ADMINS = {
    42→	"pt907",
    43→	"ptisaalt",
    44→}
    45→
    46→-- State
    47→local roundActive   = false
    48→local roundTime      = 0
    49→local timeSincePing  = 0
    50→local seekerKills    = {}  -- [player] = kill count
    51→local testingMode    = false  -- OFF by default
    52→local mapLoaded      = false
    53→local originalLighting = {}
    54→
    55→-- Map voting
    56→local MAP_OPTIONS = {
    57→	{name = "Abandoned Camp", isPlaceholder = false},
    58→	{name = "Placeholder Map 2", isPlaceholder = true},
    59→	{name = "Placeholder Map 3", isPlaceholder = true},
    60→	{name = "Placeholder Map 4", isPlaceholder = true},
    61→}
    62→local VOTING_DURATION = 15
    63→local votingActive   = false
    64→local currentVotes   = {}  -- [player] = optionIndex
    65→local voteCounts     = {0, 0, 0, 0}
    66→
    67→-- Saved workspace objects (removed during map load, restored on unload)
    68→local savedWorkspaceObjects = {}
    69→
    70→-- Forward declarations (needed by handleAdminAction)
    71→local endRound       -- forward declaration
    72→local startRound     -- forward declaration
    73→local pingAllPlayers -- forward declaration
    74→
    75→-- Prevent auto-respawn - we handle respawning manually
    76→Players.RespawnTime = 99999
    77→Players.CharacterAutoLoads = false
    78→
    79→----------------------------------------------------------------
    80→-- R6 character loading (ACS requires R6, not R15)
    81→----------------------------------------------------------------
    82→
    83→local function loadCharacter(player)
    84→	-- Create an R6 character from the player's appearance
    85→	local success, humanoidDescription = pcall(function()
    86→		return Players:GetHumanoidDescriptionFromUserId(player.UserId)
    87→	end)
    88→	if not success or not humanoidDescription then
    89→		-- Fallback: use default LoadCharacter (may be R15)
    90→		player:LoadCharacter()
    91→		return
    92→	end
    93→
    94→	local character = Players:CreateHumanoidModelFromDescription(humanoidDescription, Enum.HumanoidRigType.R6)
    95→	character.Name = player.Name
    96→
    97→	-- Inject StarterCharacterScripts (normally done by Roblox on auto-spawn)
    98→	local starterCharacterScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
    99→	if starterCharacterScripts then
   100→		for _, child in ipairs(starterCharacterScripts:GetChildren()) do
   101→			child:Clone().Parent = character
   102→		end
   103→	end
   104→
   105→	-- Note: CreateHumanoidModelFromDescription(R6) includes the default Animate script
   106→
   107→	-- Parent to workspace and assign to player
   108→	player.Character = character
   109→	character.Parent = workspace
   110→
   111→	-- Move to a team-appropriate spawn location
   112→	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
   113→	if humanoidRootPart then
   114→		local spawnPoints = workspace:FindFirstChild("SpawnPoints")
   115→		local targetSpawn = nil
   116→
   117→		if spawnPoints then
   118→			if player.Team == seekersTeam then
   119→				targetSpawn = spawnPoints:FindFirstChild("SeekerSpawn")
   120→			elseif player.Team == hidersTeam then
   121→				local hiderSpawns = {}
   122→				for _, sp in ipairs(spawnPoints:GetChildren()) do
   123→					if sp.Name:match("HiderSpawn") then
   124→						table.insert(hiderSpawns, sp)
   125→					end
   126→				end
   127→				if #hiderSpawns > 0 then
   128→					targetSpawn = hiderSpawns[math.random(#hiderSpawns)]
   129→				end
   130→			end
   131→		end
   132→
   133→		-- Fallback to the original SpawnLocation (spectators / unassigned)
   134→		if not targetSpawn then
   135→			targetSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
   136→		end
   137→
   138→		if targetSpawn then
   139→			humanoidRootPart.CFrame = targetSpawn.CFrame + Vector3.new(0, 5, 0)
   140→		end
   141→	end
   142→end
   143→
   144→----------------------------------------------------------------
   145→-- Helpers
   146→----------------------------------------------------------------
   147→
   148→local function broadcast(event, data)
   149→	gameEvent:FireAllClients(event, data)
   150→end
   151→
   152→----------------------------------------------------------------
   153→-- Map loading & atmosphere management
   154→----------------------------------------------------------------
   155→
   156→local function saveAtmosphere()
   157→	originalLighting = {
   158→		TimeOfDay = Lighting.TimeOfDay,
   159→		ClockTime = Lighting.ClockTime,
   160→		Ambient = Lighting.Ambient,
   161→		OutdoorAmbient = Lighting.OutdoorAmbient,
   162→		Brightness = Lighting.Brightness,
   163→		FogStart = Lighting.FogStart,
   164→		FogEnd = Lighting.FogEnd,
   165→		FogColor = Lighting.FogColor,
   166→		ExposureCompensation = Lighting.ExposureCompensation,
   167→		EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
   168→		EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
   169→	}
   170→	local atmosphere = Lighting:FindFirstChild("Atmosphere")
   171→	if atmosphere then
   172→		originalLighting.Atmosphere = {
   173→			Density = atmosphere.Density,
   174→			Color = atmosphere.Color,
   175→			Decay = atmosphere.Decay,
   176→			Glare = atmosphere.Glare,
   177→			Haze = atmosphere.Haze,
   178→		}
   179→	end
   180→	local sunRays = Lighting:FindFirstChild("SunRays")
   181→	if sunRays then
   182→		originalLighting.SunRaysIntensity = sunRays.Intensity
   183→	end
   184→end
   185→
   186→local function applyNightAtmosphere()
   187→	Lighting.TimeOfDay = "02:00:00"
   188→	Lighting.ClockTime = 2
   189→	Lighting.Ambient = Color3.fromRGB(45, 50, 60)
   190→	Lighting.OutdoorAmbient = Color3.fromRGB(50, 55, 70)
   191→	Lighting.Brightness = 1
   192→	Lighting.FogStart = 25
   193→	Lighting.FogEnd = 90
   194→	Lighting.FogColor = Color3.fromRGB(80, 85, 95)
   195→	Lighting.ExposureCompensation = -0.2
   196→	Lighting.EnvironmentDiffuseScale = 0.3
   197→	Lighting.EnvironmentSpecularScale = 0.3
   198→	local atmosphere = Lighting:FindFirstChild("Atmosphere")
   199→	if atmosphere then
   200→		atmosphere.Density = 0.35
   201→		atmosphere.Color = Color3.fromRGB(90, 95, 110)
   202→		atmosphere.Decay = Color3.fromRGB(60, 55, 50)
   203→		atmosphere.Glare = 0
   204→		atmosphere.Haze = 3
   205→	end
   206→	local sunRays = Lighting:FindFirstChild("SunRays")
   207→	if sunRays then
   208→		sunRays.Intensity = 0
   209→	end
   210→end
   211→
   212→local function restoreAtmosphere()
   213→	Lighting.TimeOfDay = originalLighting.TimeOfDay
   214→	Lighting.ClockTime = originalLighting.ClockTime
   215→	Lighting.Ambient = originalLighting.Ambient
   216→	Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
   217→	Lighting.Brightness = originalLighting.Brightness
   218→	Lighting.FogStart = originalLighting.FogStart
   219→	Lighting.FogEnd = originalLighting.FogEnd
   220→	Lighting.FogColor = originalLighting.FogColor
   221→	Lighting.ExposureCompensation = originalLighting.ExposureCompensation
   222→	Lighting.EnvironmentDiffuseScale = originalLighting.EnvironmentDiffuseScale
   223→	Lighting.EnvironmentSpecularScale = originalLighting.EnvironmentSpecularScale
   224→	if originalLighting.Atmosphere then
   225→		local atmosphere = Lighting:FindFirstChild("Atmosphere")
   226→		if atmosphere then
   227→			atmosphere.Density = originalLighting.Atmosphere.Density
   228→			atmosphere.Color = originalLighting.Atmosphere.Color
   229→			atmosphere.Decay = originalLighting.Atmosphere.Decay
   230→			atmosphere.Glare = originalLighting.Atmosphere.Glare
   231→			atmosphere.Haze = originalLighting.Atmosphere.Haze
   232→		end
   233→	end
   234→	if originalLighting.SunRaysIntensity then
   235→		local sunRays = Lighting:FindFirstChild("SunRays")
   236→		if sunRays then
   237→			sunRays.Intensity = originalLighting.SunRaysIntensity
   238→		end
   239→	end
   240→end
   241→
   242→local function loadMap()
   243→	if mapLoaded then return end
   244→
   245→	-- Save and remove all unrelated workspace objects
   246→	savedWorkspaceObjects = {}
   247→	for _, child in ipairs(workspace:GetChildren()) do
   248→		if not child:IsA("Camera") and not child:IsA("Terrain") then
   249→			table.insert(savedWorkspaceObjects, child)
   250→			child.Parent = ServerStorage
   251→		end
   252→	end
   253→
   254→	local mapTemplate = abandonedCamp:FindFirstChild("Abandoned Camp Map")
   255→	if mapTemplate then
   256→		mapTemplate:Clone().Parent = workspace
   257→	end
   258→	local spawnTemplate = abandonedCamp:FindFirstChild("SpawnPoints")
   259→	if spawnTemplate then
   260→		spawnTemplate:Clone().Parent = workspace
   261→	end
   262→	saveAtmosphere()
   263→	applyNightAtmosphere()
   264→	mapLoaded = true
   265→	broadcast("mapLoaded", "AbandonedCamp")
   266→	print("[HiderSeeker] Map loaded: Abandoned Camp")
   267→end
   268→
   269→local function unloadMap()
   270→	if not mapLoaded then return end
   271→	local map = workspace:FindFirstChild("Abandoned Camp Map")
   272→	if map then map:Destroy() end
   273→	local sp = workspace:FindFirstChild("SpawnPoints")
   274→	if sp then sp:Destroy() end
   275→
   276→	-- Restore saved workspace objects
   277→	for _, obj in ipairs(savedWorkspaceObjects) do
   278→		if obj.Parent then
   279→			obj.Parent = workspace
   280→		end
   281→	end
   282→	savedWorkspaceObjects = {}
   283→
   284→	restoreAtmosphere()
   285→	mapLoaded = false
   286→	broadcast("mapUnloaded", "AbandonedCamp")
   287→	print("[HiderSeeker] Map unloaded: Abandoned Camp")
   288→end
   289→
   290→----------------------------------------------------------------
   291→-- Admin helpers
   292→----------------------------------------------------------------
   293→
   294→local function isAdmin(player)
   295→	for _, name in ipairs(ADMINS) do
   296→		if player.Name:lower() == name:lower() then
   297→			return true
   298→		end
   299→	end
   300→	return false
   301→end
   302→
   303→local function sendToPlayer(player, message)
   304→	gameEvent:FireClient(player, "notification", message)
   305→end
   306→
   307→local function switchTeam(player, teamName)
   308→	local team = Teams:FindFirstChild(teamName)
   309→	if not team then
   310→		sendToPlayer(player, "Invalid team: " .. tostring(teamName))
   311→		return
   312→	end
   313→	player.Team = team
   314→	player:SetAttribute("OutForRound", false)
   315→	loadCharacter(player)
   316→	sendToPlayer(player, "Switched to team: " .. teamName)
   317→end
   318→
   319→local function giveWeapon(player, weaponName)
   320→	local toolTemplate = TOOLS:FindFirstChild(weaponName)
   321→	if not toolTemplate then
   322→		sendToPlayer(player, "Weapon not found: " .. tostring(weaponName))
   323→		return
   324→	end
   325→	-- Clear existing tools
   326→	if player.Backpack then
   327→		for _, t in ipairs(player.Backpack:GetChildren()) do
   328→			if t:IsA("Tool") then t:Destroy() end
   329→		end
   330→	end
   331→	if player.Character then
   332→		for _, t in ipairs(player.Character:GetChildren()) do
   333→			if t:IsA("Tool") then t:Destroy() end
   334→		end
   335→	end
   336→	local newTool = toolTemplate:Clone()
   337→	newTool.Parent = player.Backpack
   338→
   339→	-- Attach a flashlight to the gun so seekers can see through the fog
   340→	local handle = newTool:FindFirstChild("Handle")
   341→	if handle then
   342→		local existingLight = handle:FindFirstChild("SeekerFlashlight")
   343→		if not existingLight then
   344→			local spotLight = Instance.new("SpotLight")
   345→			spotLight.Name = "SeekerFlashlight"
   346→			spotLight.Color = Color3.fromRGB(255, 245, 220)
   347→			spotLight.Range = 70
   348→			spotLight.Brightness = 6
   349→			spotLight.Angle = 55
   350→			spotLight.Face = Enum.NormalId.Front
   351→			spotLight.Parent = handle
   352→		end
   353→	end
   354→	if player.Character and player.Character:FindFirstChild("Humanoid") then
   355→		player.Character.Humanoid:EquipTool(newTool)
   356→	end
   357→	sendToPlayer(player, "Given weapon: " .. weaponName)
   358→end
   359→
   360→local function handleAdminAction(player, action, arg, arg2)
   361→	if not isAdmin(player) then return end
   362→
   363→	if action == "testingmode" then
   364→		testingMode = not testingMode
   365→		local state = testingMode and "ON" or "OFF"
   366→		broadcast("notification", "Testing mode: " .. state)
   367→		print("[HiderSeeker] Testing mode " .. state .. " by " .. player.Name)
   368→
   369→	elseif action == "team" then
   370→		if not testingMode then
   371→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   372→			return
   373→		end
   374→		if not arg then return end
   375→		local teamName = arg:lower()
   376→		if teamName == "hiders" or teamName == "hider" then
   377→			switchTeam(player, "Hiders")
   378→		elseif teamName == "seekers" or teamName == "seeker" then
   379→			switchTeam(player, "Seekers")
   380→		elseif teamName == "spectators" or teamName == "spectator" or teamName == "spec" then
   381→			switchTeam(player, "Spectators")
   382→		else
   383→			sendToPlayer(player, "Unknown team.")
   384→		end
   385→
   386→	elseif action == "setteam" then
   387→		if not testingMode then
   388→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   389→			return
   390→		end
   391→		-- arg = player name, arg2 = team name
   392→		local targetName = arg
   393→		local teamName = arg2
   394→		if not targetName or not teamName then return end
   395→		local targetPlayer
   396→		for _, p in ipairs(Players:GetPlayers()) do
   397→			if p.Name:lower() == targetName:lower() then
   398→				targetPlayer = p
   399→				break
   400→			end
   401→		end
   402→		if not targetPlayer then
   403→			sendToPlayer(player, "Player not found: " .. tostring(targetName))
   404→			return
   405→		end
   406→		local tn = teamName:lower()
   407→		if tn == "hiders" or tn == "hider" then
   408→			switchTeam(targetPlayer, "Hiders")
   409→			sendToPlayer(player, targetPlayer.Name .. " set to Hiders")
   410→		elseif tn == "seekers" or tn == "seeker" then
   411→			switchTeam(targetPlayer, "Seekers")
   412→			sendToPlayer(player, targetPlayer.Name .. " set to Seekers")
   413→		elseif tn == "spectators" or tn == "spectator" or tn == "spec" then
   414→			switchTeam(targetPlayer, "Spectators")
   415→			sendToPlayer(player, targetPlayer.Name .. " set to Spectators")
   416→		else
   417→			sendToPlayer(player, "Unknown team: " .. teamName)
   418→		end
   419→
   420→	elseif action == "give" then
   421→		if not testingMode then
   422→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   423→			return
   424→		end
   425→		if not arg then return end
   426→		giveWeapon(player, arg)
   427→
   428→	elseif action == "startround" then
   429→		if not testingMode then
   430→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   431→			return
   432→		end
   433→		if roundActive then
   434→			sendToPlayer(player, "A round is already active.")
   435→			return
   436→		end
   437→		sendToPlayer(player, "Starting round...")
   438→		startRound()
   439→
   440→	elseif action == "endround" then
   441→		if not testingMode then
   442→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   443→			return
   444→		end
   445→		if not roundActive then
   446→			sendToPlayer(player, "No active round to end.")
   447→			return
   448→		end
   449→		endRound("Round ended by admin.")
   450→
   451→	elseif action == "respawn" then
   452→		if not testingMode then
   453→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   454→			return
   455→		end
   456→		loadCharacter(player)
   457→		sendToPlayer(player, "Respawning...")
   458→
   459→	elseif action == "ping" then
   460→		if not testingMode then
   461→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   462→			return
   463→		end
   464→		pingAllPlayers()
   465→
   466→	elseif action == "loadmap" then
   467→		if not testingMode then
   468→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   469→			return
   470→		end
   471→		loadMap()
   472→		sendToPlayer(player, "Map loaded.")
   473→
   474→	elseif action == "unloadmap" then
   475→		if not testingMode then
   476→			sendToPlayer(player, "Testing mode is OFF. Enable it first.")
   477→			return
   478→		end
   479→		unloadMap()
   480→		sendToPlayer(player, "Map unloaded.")
   481→	end
   482→end
   483→
   484→----------------------------------------------------------------
   485→-- Team & alive helpers
   486→----------------------------------------------------------------
   487→
   488→local function getAliveHiders()
   489→	local alive = {}
   490→	for _, p in ipairs(Players:GetPlayers()) do
   491→		if p.Team == hidersTeam
   492→			and p.Character
   493→			and p.Character:FindFirstChild("Humanoid")
   494→			and p.Character.Humanoid.Health > 0
   495→		then
   496→			table.insert(alive, p)
   497→		end
   498→	end
   499→	return alive
   500→end
   501→
   502→local function getAliveSeekers()
   503→	local alive = {}
   504→	for _, p in ipairs(Players:GetPlayers()) do
   505→		if p.Team == seekersTeam
   506→			and p.Character
   507→			and p.Character:FindFirstChild("Humanoid")
   508→			and p.Character.Humanoid.Health > 0
   509→		then
   510→			table.insert(alive, p)
   511→		end
   512→	end
   513→	return alive
   514→end
   515→
   516→----------------------------------------------------------------
   517→-- Seeker weapon management
   518→----------------------------------------------------------------
   519→
   520→local function clearTools(player)
   521→	if player.Backpack then
   522→		for _, tool in ipairs(player.Backpack:GetChildren()) do
   523→			if tool:IsA("Tool") then tool:Destroy() end
   524→		end
   525→	end
   526→	if player.Character then
   527→		for _, tool in ipairs(player.Character:GetChildren()) do
   528→			if tool:IsA("Tool") then tool:Destroy() end
   529→		end
   530→	end
   531→end
   532→
   533→local function giveSeekerWeapon(player)
   534→	local toolTemplate = TOOLS:FindFirstChild(SEEKER_WEAPON)
   535→	if not toolTemplate then return end
   536→
   537→	clearTools(player)
   538→
   539→	local newTool = toolTemplate:Clone()
   540→	newTool.Parent = player.Backpack
   541→
   542→	-- Attach a flashlight to the gun so seekers can see through the fog
   543→	local handle = newTool:FindFirstChild("Handle")
   544→	if handle then
   545→		local existingLight = handle:FindFirstChild("SeekerFlashlight")
   546→		if not existingLight then
   547→			local spotLight = Instance.new("SpotLight")
   548→			spotLight.Name = "SeekerFlashlight"
   549→			spotLight.Color = Color3.fromRGB(255, 245, 220)
   550→			spotLight.Range = 70
   551→			spotLight.Brightness = 6
   552→			spotLight.Angle = 55
   553→			spotLight.Face = Enum.NormalId.Front
   554→			spotLight.Parent = handle
   555→		end
   556→	end
   557→
   558→	if player.Character and player.Character:FindFirstChild("Humanoid") then
   559→		player.Character.Humanoid:EquipTool(newTool)
   560→	end
   561→
   562→	-- Seekers cannot unequip - force re-equip
   563→	newTool.Unequipped:Connect(function()
   564→		task.wait(0.1)
   565→		if newTool.Parent == player.Backpack
   566→			and player.Character
   567→			and player.Character:FindFirstChild("Humanoid")
   568→			and player.Character.Humanoid.Health > 0
   569→		then
   570→			player.Character.Humanoid:EquipTool(newTool)
   571→		end
   572→	end)
   573→end
   574→
   575→----------------------------------------------------------------
   576→-- Ping system
   577→----------------------------------------------------------------
   578→
   579→pingAllPlayers = function()
   580→	for _, player in ipairs(Players:GetPlayers()) do
   581→		if player.Character
   582→			and player.Character:FindFirstChild("Humanoid")
   583→			and player.Character.Humanoid.Health > 0
   584→		then
   585→			local old = player.Character:FindFirstChild("PingHighlight")
   586→			if old then old:Destroy() end
   587→
   588→			local highlight = Instance.new("Highlight")
   589→			highlight.Name = "PingHighlight"
   590→			highlight.FillColor = (player.Team == hidersTeam)
   591→				and Color3.new(0, 1, 0)
   592→				or  Color3.new(1, 0, 0)
   593→			highlight.OutlineColor = Color3.new(1, 1, 1)
   594→			highlight.FillTransparency = 0.5
   595→			highlight.OutlineTransparency = 0
   596→			highlight.Parent = player.Character
   597→
   598→			Debris:AddItem(highlight, PING_DURATION)
   599→		end
   600→	end
   601→	broadcast("notification", "PING! Player locations revealed!")
   602→end
   603→
   604→----------------------------------------------------------------
   605→-- Round flow
   606→----------------------------------------------------------------
   607→
   608→local function assignTeams()
   609→	local allPlayers = Players:GetPlayers()
   610→	local numPlayers = #allPlayers
   611→
   612→	-- 1 seeker per 4 players, min 1, max 3
   613→	local numSeekers = math.clamp(math.floor(numPlayers / 4), 1, 3)
   614→
   615→	-- Shuffle player list
   616→	local shuffled = {}
   617→	for _, p in ipairs(allPlayers) do table.insert(shuffled, p) end
   618→	for i = #shuffled, 2, -1 do
   619→		local j = math.random(i)
   620→		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
   621→	end
   622→
   623→	for i = 1, numSeekers do
   624→		local p = shuffled[i]
   625→		p.Team = seekersTeam
   626→		seekerKills[p] = 0
   627→	end
   628→	for i = numSeekers + 1, #shuffled do
   629→		shuffled[i].Team = hidersTeam
   630→	end
   631→end
   632→
   633→local function setupPlayer(player)
   634→	if player:GetAttribute("OutForRound") then return end
   635→
   636→	if player.Team == seekersTeam then
   637→		giveSeekerWeapon(player)
   638→	elseif player.Team == hidersTeam then
   639→		clearTools(player)
   640→		-- Give hiders a torch for visibility in the fog
   641→		local torch = TOOLS:FindFirstChild("Torch")
   642→		if torch then
   643→			torch:Clone().Parent = player.Backpack
   644→		end
   645→	end
   646→end
   647→
   648→local function onPlayerDied(player, character)
   649→	local humanoid = character:FindFirstChild("Humanoid")
   650→	if not humanoid then return end
   651→
   652→	-- Find killer from ACS creator tag
   653→	local killerTag = humanoid:FindFirstChild("creator")
   654→	local killer = killerTag and killerTag.Value
   655→
   656→	if player.Team == hidersTeam then
   657→		-- Hider is out for the round
   658→		player:SetAttribute("OutForRound", true)
   659→		broadcast("notification", player.Name .. " has been eliminated!")
   660→
   661→		if #getAliveHiders() == 0 and not testingMode then
   662→			endRound("Seekers Win! All hiders eliminated!")
   663→		end
   664→
   665→		-- Leave corpse, move to spectators
   666→		player.Team = spectatorsTeam
   667→
   668→	elseif player.Team == seekersTeam then
   669→		if testingMode then
   670→			-- In testing mode: leave corpse, move to spectators
   671→			player.Team = spectatorsTeam
   672→		else
   673→			-- In normal mode: respawn seeker after delay
   674→			task.delay(SEEKER_RESPAWN_TIME, function()
   675→				if roundActive and player.Team == seekersTeam and not player:GetAttribute("OutForRound") then
   676→					loadCharacter(player)
   677→				end
   678→			end)
   679→		end
   680→	end
   681→end
   682→
   683→----------------------------------------------------------------
   684→-- Map voting
   685→----------------------------------------------------------------
   686→
   687→local startVoting  -- forward declaration
   688→
   689→startRound = function()
   690→	roundActive   = true
   691→	roundTime     = ROUND_DURATION
   692→	timeSincePing = 0
   693→
   694→	-- Load the map before spawning players
   695→	loadMap()
   696→
   697→	-- In testing mode, keep current team assignments
   698→	if not testingMode then
   699→		assignTeams()
   700→	end
   701→
   702→	-- Spawn all players
   703→	for _, player in ipairs(Players:GetPlayers()) do
   704→		player:SetAttribute("OutForRound", false)
   705→		loadCharacter(player)
   706→	end
   707→
   708→	task.wait(1)  -- wait for characters to load
   709→
   710→	for _, player in ipairs(Players:GetPlayers()) do
   711→		setupPlayer(player)
   712→	end
   713→
   714→	broadcast("mapAnnouncement", "Abandoned Camp")
   715→	broadcast("notification", "Round Started! Seekers - find the hiders!")
   716→
   717→	-- Round timer loop
   718→	task.spawn(function()
   719→		while roundActive and roundTime > 0 do
   720→			local mins = math.floor(roundTime / 60)
   721→			local secs = roundTime % 60
   722→			broadcast("timer", string.format("Time: %d:%02d", mins, secs))
   723→
   724→			timeSincePing = timeSincePing + 1
   725→			if timeSincePing >= PING_INTERVAL then
   726→				timeSincePing = 0
   727→				pingAllPlayers()
   728→			end
   729→
   730→			task.wait(1)
   731→			roundTime = roundTime - 1
   732→
   733→			if #getAliveHiders() == 0 and not testingMode then
   734→				endRound("Seekers Win! All hiders eliminated!")
   735→				return
   736→			end
   737→		end
   738→
   739→		if roundActive then
   740→			endRound("Hiders Win! Time ran out!")
   741→		end
   742→	end)
   743→end
   744→
   745→startVoting = function()
   746→	-- Wait for enough players
   747→	while #Players:GetPlayers() < MIN_PLAYERS do
   748→		broadcast("timer", "Waiting for players...")
   749→		task.wait(1)
   750→	end
   751→
   752→	votingActive = true
   753→	currentVotes = {}
   754→	voteCounts = {0, 0, 0, 0}
   755→
   756→	local optionNames = {}
   757→	for _, opt in ipairs(MAP_OPTIONS) do
   758→		table.insert(optionNames, opt.name)
   759→	end
   760→
   761→	broadcast("votingStart", {options = optionNames, duration = VOTING_DURATION})
   762→	print("[HiderSeeker] Voting started")
   763→
   764→	for i = VOTING_DURATION, 1, -1 do
   765→		if not votingActive then return end
   766→		broadcast("votingTimer", i)
   767→		task.wait(1)
   768→	end
   769→
   770→	votingActive = false
   771→
   772→	-- Determine winner (most votes; tie goes to lowest index)
   773→	local maxVotes = -1
   774→	local winnerIndex = 1
   775→	for i, count in ipairs(voteCounts) do
   776→		if count > maxVotes then
   777→			maxVotes = count
   778→			winnerIndex = i
   779→		end
   780→	end
   781→
   782→	-- If nobody voted, default to option 1 (Abandoned Camp)
   783→	if maxVotes <= 0 then
   784→		winnerIndex = 1
   785→	end
   786→
   787→	local winner = MAP_OPTIONS[winnerIndex]
   788→	print("[HiderSeeker] Vote winner: " .. winner.name .. " (" .. maxVotes .. " votes)")
   789→
   790→	if winner.isPlaceholder then
   791→		broadcast("votingEnd", {winner = winner.name, restart = true})
   792→		task.wait(3)
   793→		startVoting()  -- Restart voting
   794→	else
   795→		broadcast("votingEnd", {winner = winner.name, restart = false})
   796→		task.wait(2)
   797→		startRound()
   798→	end
   799→end
   800→
   801→endRound = function(message)
   802→	if not roundActive then return end
   803→	roundActive = false
   804→
   805→	broadcast("roundEnd", message)
   806→	print("[HiderSeeker] " .. message)
   807→
   808→	task.wait(5)  -- show results for 5 seconds
   809→
   810→	-- Unload the map so players respawn at the default spawn
   811→	unloadMap()
   812→
   813→	-- Reset everyone to spectators
   814→	for _, player in ipairs(Players:GetPlayers()) do
   815→		player:SetAttribute("OutForRound", false)
   816→		player.Team = spectatorsTeam
   817→		seekerKills[player] = 0
   818→		loadCharacter(player)
   819→	end
   820→
   821→	-- Intermission
   822→	for i = INTERMISSION_TIME, 1, -1 do
   823→		broadcast("timer", "Next vote in " .. i .. "...")
   824→		task.wait(1)
   825→	end
   826→
   827→	-- Start voting for the next map
   828→	startVoting()
   829→end
   830→
   831→----------------------------------------------------------------
   832→-- Player connections
   833→----------------------------------------------------------------
   834→
   835→local function onPlayerAdded(player)
   836→	player:SetAttribute("OutForRound", false)
   837→	player.Team = spectatorsTeam
   838→
   839→	-- Spawn the player (CharacterAutoLoads is disabled)
   840→	loadCharacter(player)
   841→
   842→	player.CharacterAdded:Connect(function(character)
   843→		local humanoid = character:WaitForChild("Humanoid")
   844→		humanoid.Died:Connect(function()
   845→			onPlayerDied(player, character)
   846→		end)
   847→
   848→		if roundActive or testingMode then
   849→			task.wait(0.5)
   850→			setupPlayer(player)
   851→		end
   852→	end)
   853→end
   854→
   855→-- Setup existing players
   856→for _, player in ipairs(Players:GetPlayers()) do
   857→	onPlayerAdded(player)
   858→end
   859→
   860→Players.PlayerAdded:Connect(onPlayerAdded)
   861→
   862→Players.PlayerRemoving:Connect(function(player)
   863→	seekerKills[player] = nil
   864→	if roundActive then
   865→		if #getAliveHiders() == 0 then
   866→			endRound("Seekers Win! All hiders eliminated!")
   867→		elseif #getAliveSeekers() == 0 then
   868→			endRound("Hiders Win! All seekers left!")
   869→		end
   870→	end
   871→end)
   872→
   873→----------------------------------------------------------------
   874→-- Map vote handler
   875→----------------------------------------------------------------
   876→
   877→mapVote.OnServerEvent:Connect(function(player, optionIndex)
   878→	if not votingActive then return end
   879→	if typeof(optionIndex) ~= "number" then return end
   880→	if optionIndex < 1 or optionIndex > #MAP_OPTIONS then return end
   881→
   882→	-- Remove old vote
   883→	local oldVote = currentVotes[player]
   884→	if oldVote then
   885→		voteCounts[oldVote] = voteCounts[oldVote] - 1
   886→	end
   887→
   888→	-- Record new vote
   889→	currentVotes[player] = optionIndex
   890→	voteCounts[optionIndex] = voteCounts[optionIndex] + 1
   891→
   892→	broadcast("votingUpdate", voteCounts)
   893→end)
   894→
   895→----------------------------------------------------------------
   896→-- Admin RemoteEvent handler
   897→----------------------------------------------------------------
   898→adminAction.OnServerEvent:Connect(function(player, action, arg, arg2)
   899→	handleAdminAction(player, action, arg, arg2)
   900→end)
   901→
   902→----------------------------------------------------------------
   903→-- Boot the game loop
   904→----------------------------------------------------------------
   905→
   906→task.wait(2)
   907→if testingMode then
   908→	broadcast("timer", "Testing Mode - use admin menu")
   909→	broadcast("notification", "Testing mode is ON. Use the admin menu to switch teams and start rounds.")
   910→else
   911→	startVoting()
   912→end