--[[@
	**Spend**: what launching a shot uses up, and what that becomes where it lands (`LandingService`)
	- **A thrown weapon** leaves its thrower's inventory, and lands as a `Weapon` pickup in its own tier
	- **An arrow** comes off the string, and lands as an `Arrow` pickup; shooters without a quiver spend nothing and leave nothing
	- Returns whether the shot may go, and what it leaves
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local LandingTypes = require("../LandingService/Types")

type Drop = LandingTypes.Drop

local Spend = {}

local WEAPON = "Weapon"

local function thrown(character: Model, weapon: string, settings: any): (boolean, Drop?)
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool or tool.Name ~= weapon then return false, nil end

	local drop: Drop = {
		Kind = WEAPON,
		Item = weapon,
		Details = { [WeaponTiers.Attribute] = character:GetAttribute(WeaponTiers.EquippedAttribute) },
		LodgeTime = settings.lodge_time,
		Kept = true,
	}

	tool:Destroy()

	return true, drop
end

local function arrow(player: Player, settings: any): (boolean, Drop?)
	local quivers = Jloader.GetService("QuiverService")
	local loosed, counted = quivers:Loose(player)

	if not loosed or not counted or typeof(settings.model) ~= "string" then return loosed, nil end

	return true, quivers:Spent(settings.model)
end

function Spend.Take(player: Player, character: Model, settings: any): (boolean, Drop?)
	if settings.thrown then return thrown(character, settings.thrown, settings) end

	return arrow(player, settings)
end

return Spend
