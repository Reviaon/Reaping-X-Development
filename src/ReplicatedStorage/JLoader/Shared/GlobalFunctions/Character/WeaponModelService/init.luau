--[[@
	**WeaponModelService** (server): copies of a weapon's own mesh, for showing it outside the hand
	- **Used by** `SheatheService` (worn on the body) and `PickupService` (lying in the world)
	- **Tier:** each tier has its own mesh, and the native tier's comes from the weapon's rig
	- **Build** keeps only what draws the mesh (`Config.Kept`), and returns its offset from the rig's mesh, as in the hand
]]
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local ServerController = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Controllers/ServerController")

local Config = require("@self/Config")

local WeaponModelService = { Config = Config }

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

function WeaponModelService.Offset(source: BasePart): CFrame
	local offset = source:GetAttribute(Config.OffsetAttribute)
	return if typeof(offset) == "CFrame" then offset else CFrame.identity
end

function WeaponModelService.Tier(weapon: string, requested: any): (string, BasePart?)
	return ServerController.CharacterProfile.ResolveTier(weapon, requested)
end

function WeaponModelService.Build(weapon: string, requested: any): (BasePart?, CFrame)
	local _, variant = WeaponModelService.Tier(weapon, requested)
	local source = variant or native(weapon)
	if not source then return nil, CFrame.identity end

	local piece = source:Clone()

	for _, child in piece:GetChildren() do
		if not kept(child) then
			child:Destroy()
		end
	end

	return piece, WeaponModelService.Offset(source)
end

return WeaponModelService
