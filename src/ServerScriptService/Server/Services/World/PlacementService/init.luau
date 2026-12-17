--[[@
	**PlacementService**: puts down what players carry as placeables (tents, campfires)
	- **Tool** builds the Tool a player holds to place one; `PickupService`'s `Placeable` kind hands them out
	- **Holding** sets `IsPlacing` on a character while it holds one, which locks combat (`StatusLibrary.CombatLock`)
	- **RequestPlace** (from the placing client's `PlacementHandler`) asks to put the held one down at a pivot; `Check` repeats the client's `PlacementRules` checks and the server's own
	- **Put** puts one down from code, unchecked. Everything put down goes under `PlacementRules.Config.Folder`, stamped with `PlacedAt` so clients can play its landing; `Placed` fires with the player, the placeable and the model
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Build = require("@self/Build")
local Check = require("@self/Check")
local Holding = require("@self/Holding")
local Tool = require("@self/Tool")

local PlacementService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "RequestPlace" },
		Basic = { "Placed" },
	},
})

local started = false

function PlacementService:Tool(name: string): Tool?
	return Tool.Make(name)
end

function PlacementService:Put(name: string, pivot: CFrame, owner: Player?): Model?
	return Build.Put(name, pivot, owner)
end

function PlacementService:Request(player: Player, pivot: unknown)
	local request = Check.Request(player, pivot)
	if not request then return end

	local model = Build.Put(request.Name, request.Pivot, player)
	if not model then return end

	request.Tool:Destroy()
	self.Placed:Fire(player, request.Name, model)
end

function PlacementService:Init()
	if started then return end
	started = true

	self.RequestPlace:Connect(function(player: Player, pivot: unknown)
		self:Request(player, pivot)
	end)

	Holding.Follow()
end

return PlacementService
