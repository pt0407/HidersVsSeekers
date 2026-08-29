-- SkinConfig: Defines all playable skins and their properties
-- Hiders use R6 models from Workspace.Character Models.Playable
-- Seekers on Abandoned Camp are forced to Infected Ranger Silas

local Skins = {
	-- Free skins (hiders can choose these)
	John = {
		name = "John",
		cost = 0,
		modelPath = "Workspace.Character Models.Playable.John",
		isRanger = false,
	},
	Jane = {
		name = "Jane",
		cost = 0,
		modelPath = "Workspace.Character Models.Playable.Jane",
		isRanger = false,
	},
	Billy = {
		name = "Billy",
		cost = 0,
		modelPath = "Workspace.Character Models.Playable.Billy",
		isRanger = false,
	},
	Betty = {
		name = "Betty",
		cost = 0,
		modelPath = "Workspace.Character Models.Playable.Betty",
		isRanger = false,
	},
	-- Paid skin
	["Ranger Silas"] = {
		name = "Ranger Silas",
		cost = 100,
		-- R6 ranger: apply ranger shirt/pants to R6 body
		isRanger = true,
		shirtId = 1457702551,
		pantsId = 1312892756,
		hatMeshId = 22943885,
		hatTextureId = 22943877,
		bodyColor = Color3.fromRGB(101, 95, 86),
	},
}

-- Seeker skin on Abandoned Camp (forced)
local SEEKER_SKIN = "Ranger Silas"

-- Default skin for new players
local DEFAULT_SKIN = "John"

return {
	Skins = Skins,
	SeekerSkin = SEEKER_SKIN,
	DefaultSkin = DEFAULT_SKIN,
}
