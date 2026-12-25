local DodgeVisuals = {}

local Jloader = require("@game/ReplicatedStorage/JLoader")
local VisualsCore = require("../Combat/VisualsCore")
local DashDebris = require("./DashDebris")

DodgeVisuals.Settings = {
	Assets = "ReplicatedStorage/Storage/Particles/MovementVFX/Dodge",
	Parent = "Workspace/World/Visuals",

	SyncPosition = false,

	Lifetime = 3,
	Sustain = "Recolor",

	Ground = { --@ Emitters only kicked up when the dodge starts on a dry floor
		Emitters = { "Smoke" }, --@ Dropped from the kit when the body is off the ground as it dodges, or in water
		Reach = 4, --@ Studs below the root the floor must be within (a standing root is 3 up)
	},

	Directions = {
		W = "FrontDash",
		S = "BackDash",
		A = "LeftDash",
		D = "RightDash",
	},
}

local active = setmetatable({}, { __mode = "k" })

local function dusty(character: Model, root: BasePart): boolean
	local ignore: { Instance } = { character }
	local world = workspace:FindFirstChild("World")

	for _, name in { "Live", "Visuals" } do
		local folder = world and world:FindFirstChild(name)

		if folder then
			table.insert(ignore, folder)
		end
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true

	local floor = workspace:Raycast(root.Position, Vector3.yAxis * -DodgeVisuals.Settings.Ground.Reach, params)

	return floor ~= nil and not Jloader.GlobalFunctions.Water.Submerged(floor.Position)
end

local function replace(character: Model)
	local entry = active[character]

	if entry then
		if entry.Emission then
			entry.Emission:Clear()
		end

		if entry.Effect then
			entry.Effect:Destroy()
		end
	end

	entry = {}
	active[character] = entry

	return entry
end

DodgeVisuals.Dodge = function(Info)
	local settings = DodgeVisuals.Settings
	local character = Info.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local assetName = settings.Directions[Info.Direction]

	if not root or not assetName then return end

	if not Info.Redirect then
		DashDebris.Trail(Info)
	end

	local assets = Info.GetPath:ReadPath(settings.Assets)
	local asset = assets and assets:FindFirstChild(assetName)

	if not asset then return end

	local entry = replace(character)
	local strip = if dusty(character, root) then nil else settings.Ground.Emitters
	local delay = Info.Redirect and 0 or asset:GetAttribute("EmitDelay") or 0
	local sustain = typeof(Info.Duration) == "number" and {
		Name = settings.Sustain,
		Duration = Info.Duration - delay,
	} or nil

	local afterimage = Jloader.GlobalFunctions.Afterimage
	local color = afterimage.Color(character)
	local recolor = color and {
		Name = afterimage.Emitter,
		Color = color,
	} or nil

	task.delay(delay, function()
		if not root.Parent or active[character] ~= entry then return end

		entry.Effect, entry.Emission = VisualsCore.SpawnEffect(Info, settings, asset, root, { Sustain = sustain, Recolor = recolor, Strip = strip })
	end)
end

return DodgeVisuals
