--[[@
	**RetrievalService**: the helicopter that collects a fallen tribute's body
	- **When:** `Config.Delay` seconds after a tribute dies (`TributeService.Died`)
	- **Whether** (`Sky`): only a body with open sky straight above it (`Sky.Shaft`); grass, bushes and water don't count as cover, so a body in a lake is collected (Jae), and one under a canopy, overhang or roof is left (`CorpseIrretrievable`)
	- **How high:** at least `Sky.Hover` above the body and `Sky.Clearance` over anything under its rotor; a body deeper than `Sky.MaxCable` below that is left too
	- **Where from** (`Route`): out of the arena's border and back through it (Jae: the arena is an illusion), from the side nearest the body; flying faster across a big arena so neither leg takes more than `Longest`
	- **The flight**: one plan of server times and points sent to every client (`Dispatch`), who fly the helicopter themselves (`RetrievalHandler`); nothing moves on the server
	- **The body** (`Pickup`): marked `CorpseRetrieving` when it is sent, so mobs stop eating it; at the grab it is marked `CorpseGrabbed` (every client copies it onto its stretcher) and removed `Grace` seconds later, or the player respawns if it is still their body
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Pickup = require("@self/Pickup")
local Route = require("@self/Route")
local Sky = require("@self/Sky")

local RetrievalService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Remote = { "Dispatch" } },
})

local flights = 0

function RetrievalService:Send(character: Model): boolean
	local corpse = Pickup.Body(character)
	local point = corpse and Pickup.Point(corpse)
	if not corpse or not point then return false end

	local hover = Sky.Open(point) and Sky.Hover(point)

	if not hover then
		Pickup.Leave(corpse)
		return false
	end

	flights += 1

	local id = flights
	local now = workspace:GetServerTimeNow()
	local plan = Route.Plan(id, point, hover, now)

	Pickup.Claim(corpse, id)
	self.Dispatch:FireAll(plan)

	task.delay(plan.Lowered - now, Pickup.Take, character, id)

	return true
end

function RetrievalService:Load()
	Jloader.GetService("TributeService").Died:Connect(function(player: Player)
		local character = player.Character
		if not character then return end

		task.delay(Config.Delay, function()
			self:Send(character)
		end)
	end)
end

return RetrievalService
