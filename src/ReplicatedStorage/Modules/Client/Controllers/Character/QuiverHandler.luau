--[[@
	**QuiverHandler**: this client's side of the spent arrows lying in the world
	- **Hand-off:** when the server's arrow for a shot arrives, this client's own stuck copy of it goes, so there is only ever one
	- **Their prompts** are `PickupHandler`'s, like any pickup's
]]
local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local QuiverHandler = Jloader.CreateHandler({ Name = script.Name })

local AmmoService = Jloader.GlobalFunctions.AmmoService
local ProjectileService = Jloader.GlobalFunctions.ProjectileService

local PICKUP = AmmoService.Config.Pickup

local started = false

local function shotOf(arrow: Instance): string?
	local id = arrow:GetAttribute(PICKUP.Shot)
	return if typeof(id) == "string" then id else nil
end

local function added(arrow: Instance)
	local id = shotOf(arrow)

	if id then
		ProjectileService.Claim(id)
	end
end

local function removed(arrow: Instance)
	local id = shotOf(arrow)

	if id then
		ProjectileService.Unclaim(id)
	end
end

function QuiverHandler:Load()
	if started then return end
	started = true

	CollectionService:GetInstanceAddedSignal(PICKUP.Tag):Connect(added)
	CollectionService:GetInstanceRemovedSignal(PICKUP.Tag):Connect(removed)

	for _, arrow in CollectionService:GetTagged(PICKUP.Tag) do
		task.spawn(added, arrow)
	end
end

return QuiverHandler
