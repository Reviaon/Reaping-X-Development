local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local WeaponModelService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/WeaponModelService")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local Config = require("./Config")
local Types = require("./Types")

local Rack = {}

local KEY_ATTRIBUTE = "Sheathe"

local function containerOf(character: Model): Model
	local existing = character:FindFirstChild(Config.Sheathed)
	if existing and existing:IsA("Model") then return existing end

	local container = Instance.new("Model")
	container.Name = Config.Sheathed
	container.Parent = character

	return container
end

local function hang(character: Model, container: Model, sheathed: Types.Sheathed)
	local centre = GearService.Centre(sheathed.Model)
	local limb = GearService.Limb(character, sheathed.Model)
	if not centre or not limb then return end

	local tool = sheathed.Tool
	local piece, offset = WeaponModelService.Build(GearService.Weapon(tool), tool:GetAttribute(WeaponTiers.Attribute))
	if not piece then return end

	local pose = sheathed.Pose
	local placed = centre.CFrame:ToObjectSpace(pose.CFrame)
	local sway = sheathed.Model:GetAttribute(Config.SwayAttribute)

	piece:SetAttribute(KEY_ATTRIBUTE, sheathed.Key)

	GearService.Hang({
		Piece = piece,
		Name = Config.Prefix .. GearService.Weapon(tool),
		Limb = limb,
		Offset = placed * WeaponModelService.Offset(pose):Inverse() * offset,
		Container = container,
		Pivot = GearService.Pivot(pose, placed),
		Sway = if typeof(sway) == "string" then sway else nil,
	})
end

function Rack.Show(character: Model, chosen: { [string]: Types.Sheathed })
	local container = containerOf(character)
	local missing: { [string]: Types.Sheathed } = {}

	for _, sheathed in chosen do
		missing[sheathed.Key] = sheathed
	end

	for _, piece in container:GetChildren() do
		local key = piece:GetAttribute(KEY_ATTRIBUTE)

		if typeof(key) == "string" and missing[key] then
			missing[key] = nil
		else
			piece:Destroy()
		end
	end

	for _, sheathed in missing do
		hang(character, container, sheathed)
	end
end

return Rack
