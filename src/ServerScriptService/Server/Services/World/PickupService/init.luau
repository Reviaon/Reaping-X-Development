--[[@
	**PickupService**: anything lying in the world that a player can pick up
	- **Offer** puts a prompt on something already in place (a landed arrow)
	- **Place** builds an item of a kind and lays it on a surface; **Drop** lays it on the ground near a point
	- **Make**, **Lay** and **Still** are its steps on their own, for anything that places an item itself (`LandingService`)
	- **Spots** are parts tagged `PickupSpot` in the place, each filled with the pickup its attributes name (`Spots`)
	- **Kinds** (`Kinds/<Kind>`) build an item and hand it over; `Libraries/PickupLibrary/<Kind>` (optional) says who may take it. A new kind is a new module, no change here
	- **Taking** (`Offers`): the first player allowed to, in reach and not stunned or held gets it, once. `Taken` fires with the player, the offer and where it lay; `Swiped` tells every other client, so they aim the taker's arm at it (`SwipeHandler`)
	- **The prompt** is Roblox's own ProximityPrompt (`Prompt`); each client's `PickupHandler` hides the ones its player can't take
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Ground = require("@self/Ground")
local Offers = require("@self/Offers")
local Registry = require("@self/Registry")
local Rest = require("@self/Rest")
local Spots = require("@self/Spots")
local Types = require("@self/Types")

local PickupService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Remote = { "Swiped" } },
})

PickupService.Taken = Offers.Taken
PickupService.Config = Config

Offers.Taken:Connect(function(player: Player, _offer: Types.Offer, point: Vector3)
	local character = player.Character

	if character then
		PickupService.Swiped:FireExcept(player, character, point)
	end
end)

function PickupService:Offer(instance: PVInstance, offer: Types.Offer): boolean
	return Offers.Put(instance, offer)
end

function PickupService:Make(kind: string, item: string, details: Types.Details?): Types.Made?
	local maker = Registry.Find(kind)

	if not maker then
		warn(`[PickupService] No kind "{kind}" in PickupService.Kinds`)
		return nil
	end

	local made = maker.Make(item, details or {})

	if not made then
		warn(`[PickupService] "{kind}" has no item "{item}"`)
	end

	return made
end

function PickupService:Lay(instance: PVInstance, surface: CFrame)
	Rest.Lay(instance, surface)
end

function PickupService:Still(instance: PVInstance)
	Rest.Still(instance)
end

function PickupService:Place(kind: string, item: string, surface: CFrame, details: Types.Details?, lifetime: number?): PVInstance?
	local made = self:Make(kind, item, details)
	if not made then return nil end

	Rest.Lay(made.Instance, surface)

	local offered = Offers.Put(made.Instance, {
		Kind = kind,
		Item = item,
		Label = made.Label,
		Details = made.Details or details,
		Lifetime = lifetime,
		Give = made.Give,
	})

	return if offered then made.Instance else nil
end

function PickupService:Drop(kind: string, item: string, near: Vector3, details: Types.Details?, lifetime: number?): PVInstance?
	local surface = Ground.Near(near)
	return if surface then self:Place(kind, item, surface, details, lifetime) else nil
end

function PickupService:Ground(near: Vector3, scatter: number?): CFrame?
	return Ground.Near(near, scatter)
end

function PickupService:Kinds(): { string }
	return Registry.Kinds()
end

function PickupService:Items(kind: string): { string }
	local maker = Registry.Find(kind)
	local items = if maker then maker.Items() else {}

	table.sort(items)

	return items
end

function PickupService:Load()
	Spots.Follow(function(kind: string, item: string, surface: CFrame, details: Types.Details): PVInstance?
		return self:Place(kind, item, surface, details)
	end)
end

return PickupService
