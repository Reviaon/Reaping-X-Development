--[[@
	**RetrievalService**: the helicopter that collects a fallen tribute's body
	- **When:** `Config.Delay` seconds after a tribute dies (`TributeService.Died`)
	- **Whether** (`Sky`): only a body with open sky straight above it (`Sky.Shaft`); grass, bushes and water don't count as cover, so a body in a lake is collected (Jae), and one under a canopy, overhang or roof is left (`CorpseIrretrievable`)
	- **How high:** at least `Sky.Hover` above the body and each `Sky.Under` clearance over anything under its hull and wings; a body deeper than `Sky.MaxCable` below that is left too
	- **Where from** (`Route`): out of the arena's border and back through it (Jae: the arena is an illusion), from the side nearest the body with room to come in fast
	- **The way in** (`RunIn`): laid over what is really there: down from the border onto the treetops, across them, and round the body into the hover, never outside the border
	- **The flight**: one plan of server times and points sent to every client (`Dispatch`), who fly the helicopter themselves (`RetrievalHandler`); nothing moves on the server
	- **The body** (`Pickup`): marked `CorpseRetrieving` when it is sent, so mobs stop eating it; at the grab it is marked `CorpseGrabbed` (every client copies it into its claw) and removed `Grace` seconds later, or the player respawns if it is still their body
	- **The turret** (`Turret`): a living tribute whose shot bounces off its hull (`RangedService/Ricochet` calls `Struck`) angers it; the guns turn on whoever hit it last (`Engage`), then fire real rounds (`Round`, `Landed`) without ever pausing, into their cover too, until they die, are out of reach, or it has flown. `Shelled` fires on the server with where each round will come down
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("@self/Config")
local Pickup = require("@self/Pickup")
local Route = require("@self/Route")
local Sky = require("@self/Sky")
local Turret = require("@self/Turret")

local RetrievalService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "Dispatch", "Engage", "Round", "Landed" },
		Basic = { "Shelled" },
	},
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
	local plan = Route.Plan(id, point, Pickup.Along(corpse), hover, now)

	Pickup.Claim(corpse, id)
	Carrier.Add(plan)
	self.Dispatch:FireAll(plan)

	task.delay(plan.Lowered - now, Pickup.Take, character, id)
	task.delay(plan.Gone - now, Carrier.Remove, id)

	return true
end

function RetrievalService:Struck(id: number, shooter: Model)
	Turret.Provoke(id, shooter)
end

function RetrievalService:Provoke(target: Model): boolean
	local root = target:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false end

	local best, nearest = nil, math.huge
	local now = workspace:GetServerTimeNow()

	for id, plan in Carrier.All() do
		local distance = (Carrier.Pose(plan, now).Position - root.Position).Magnitude

		if distance < nearest then
			best, nearest = id, distance
		end
	end

	return best ~= nil and Turret.Provoke(best, target)
end

function RetrievalService:Load()
	Turret.Watch(self)

	Jloader.GetService("TributeService").Died:Connect(function(player: Player)
		local character = player.Character
		if not character then return end

		task.delay(Config.Delay, function()
			self:Send(character)
		end)
	end)
end

return RetrievalService
