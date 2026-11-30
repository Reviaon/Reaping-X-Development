local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local ServerController = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Controllers/ServerController")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local Config = require("./Config")

local Display = {}

local function native(weapon: string): BasePart?
	local data = CombatConfig.WeaponConfig[weapon]
	local rig = data and data.Rig and GearService.Find(Config.Rigs, data.Rig)
	if not rig then return nil end

	for _, joint in rig:GetDescendants() do
		if not joint:IsA("Motor6D") then continue end

		local piece = joint.Part1
		if piece and piece.Parent == rig and not Config.Limbs[piece.Name] then return piece end
	end

	return nil
end

local function kept(child: Instance): boolean
	for _, class in Config.Kept do
		if child:IsA(class) then return true end
	end

	return false
end

function Display.Offset(source: BasePart): CFrame
	local offset = source:GetAttribute(Config.OffsetAttribute)
	return if typeof(offset) == "CFrame" then offset else CFrame.identity
end

function Display.Tier(tool: Tool): (string, BasePart?)
	return ServerController.CharacterProfile.ResolveTier(tool.Name, tool:GetAttribute(WeaponTiers.Attribute))
end

function Display.Build(tool: Tool): (BasePart?, CFrame)
	local _, variant = Display.Tier(tool)
	local source = variant or native(tool.Name)
	if not source then return nil, CFrame.identity end

	local piece = source:Clone()

	for _, child in piece:GetChildren() do
		if not kept(child) then
			child:Destroy()
		end
	end

	return piece, Display.Offset(source)
end

return Display
