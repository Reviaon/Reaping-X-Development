--[[@
	**SupplyRules**: what players collect off the ground (sticks, rocks), read the same way by the server and every client
	- **Supplies** are modules in `Libraries/SupplyLibrary`, found by name: how many one player carries, and what they are called
	- **Carried** as one Tool for each kind, holding the whole stack (`Config.Count`) and named after it (`Rock x3`). The weapon it is held as is the `WeaponsLibrary` entry of the same name
	- **`Count`** is what a player has of one, and `Room` how many more they can take. Crafting reads the first and takes them with `SupplyService:Spend`
	- **Only `SupplyService`** (server) changes a stack
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")

local Config = require("@self/Config")
local Types = require("@self/Types")

local SupplyRules = { Config = Config }

local supplies: { [string]: Types.Supply }? = nil

local function gather(): { [string]: Types.Supply }
	if supplies then return supplies end

	local found: { [string]: Types.Supply } = {}
	local library: Instance = ReplicatedStorage

	for _, segment in Config.Library do
		library = library:WaitForChild(segment)
	end

	for _, module in library:GetChildren() do
		if not module:IsA("ModuleScript") then continue end

		local loaded, supply = pcall(require, module)

		if loaded then
			found[module.Name] = supply
		else
			warn(`[SupplyRules] "{module:GetFullName()}" failed to load: {supply}`)
		end
	end

	supplies = found

	return found
end

function SupplyRules.Entry(name: string?): Types.Supply?
	return if name then gather()[name] else nil
end

function SupplyRules.Names(): { string }
	local names: { string } = {}

	for name in gather() do
		table.insert(names, name)
	end

	table.sort(names)

	return names
end

function SupplyRules.Label(name: string): string
	local supply = SupplyRules.Entry(name)
	return supply and supply.Label or name
end

function SupplyRules.Left(tool: Instance): number
	local count = tool:GetAttribute(Config.Count)
	return if typeof(count) == "number" then count else 1
end

function SupplyRules.Tool(player: Player, name: string): Tool?
	local function among(place: Instance?): Tool?
		for _, tool in GearService.Carried.Tools(place) do
			if GearService.Weapon(tool) == name then return tool end
		end

		return nil
	end

	return among(player.Character) or among(player:FindFirstChildOfClass("Backpack"))
end

function SupplyRules.Count(player: Player, name: string): number
	local tool = SupplyRules.Tool(player, name)
	return if tool then SupplyRules.Left(tool) else 0
end

function SupplyRules.Room(player: Player, name: string): number
	local supply = SupplyRules.Entry(name)
	return if supply then math.max(supply.Carry - SupplyRules.Count(player, name), 0) else 0
end

return SupplyRules
