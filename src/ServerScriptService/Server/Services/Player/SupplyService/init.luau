--[[@
	**SupplyService**: what players collect off the ground (sticks, rocks), and where it lies
	- **What there is** and who carries how much is `SupplyRules`; one kind is one Tool, holding the whole stack
	- **`Give`** adds to a player's stack as far as they have room, and **`Spend`** takes off it, or nothing if they have too few: what a recipe calls for
	- **`Throw`** spends the one in the hand; the next is in it a moment later (`Held`)
	- **`Scatter`** lays them over the arena around the players, from the arena's own `Supplies`
	- **A new supply** is a `SupplyLibrary` module, a `WeaponsLibrary` entry and rig of that name to hold it by, and a line in the arenas it lies in
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local ServerController = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Controllers/ServerController")
local SupplyRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/SupplyRules")

local Held = require("@self/Held")
local Scatter = require("@self/Scatter")

local SupplyService = Jloader.CreateService({ Name = script.Name })

local changes = 0

local function changed(player: Player)
	local character = player.Character
	if not character then return end

	changes += 1
	character:SetAttribute(SupplyRules.Config.Changed, changes)
end

local function write(player: Player, tool: Tool, name: string, count: number)
	local label = SupplyRules.Label(name)

	tool:SetAttribute(SupplyRules.Config.Count, count)
	tool.Name = if count > 1 then `{label} x{count}` else label
	changed(player)
end

function SupplyService:Give(player: Player, name: string, amount: number?): boolean
	local taken = math.min(amount or 1, SupplyRules.Room(player, name))
	if taken <= 0 then return false end

	local tool = SupplyRules.Tool(player, name)

	if tool then
		write(player, tool, name, SupplyRules.Left(tool) + taken)
		return true
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return false end

	local built, problem = ServerController.CharacterProfile.BuildWeaponTool(name)

	if not built then
		warn(`[SupplyService] {problem}`)
		return false
	end

	built:SetAttribute(GearService.Config.Weapon, name)
	built.Parent = backpack
	write(player, built, name, taken)

	return true
end

function SupplyService:Spend(player: Player, name: string, amount: number?): boolean
	local tool = SupplyRules.Tool(player, name)
	local left = if tool then SupplyRules.Left(tool) - (amount or 1) else -1
	if not tool or left < 0 then return false end

	if left > 0 then
		write(player, tool, name, left)
	else
		tool:Destroy()
		changed(player)
	end

	return true
end

function SupplyService:Throw(player: Player, name: string): boolean
	if not self:Spend(player, name) then return false end

	local character = player.Character

	if character and SupplyRules.Count(player, name) > 0 then
		Held.Redraw(character)
	end

	return true
end

function SupplyService:Load()
	Scatter.Start()
end

return SupplyService
