--[[@
	**LandedHandler**: this client's side of the arrows and thrown weapons lying where they landed
	- **Hand-off:** when the server's real one for a shot arrives, this client's own stuck copy of it goes, so there is only ever one
	- **Their prompts** are `PickupHandler`'s, like any pickup's
]]
local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local LandedHandler = Jloader.CreateHandler({ Name = script.Name })

local ProjectileService = Jloader.GlobalFunctions.ProjectileService

local LANDED = ProjectileService.Config.Landed

local started = false

local function shotOf(landed: Instance): string?
	local id = landed:GetAttribute(LANDED.Shot)
	return if typeof(id) == "string" then id else nil
end

local function added(landed: Instance)
	local id = shotOf(landed)

	if id then
		ProjectileService.Claim(id)
	end
end

local function removed(landed: Instance)
	local id = shotOf(landed)

	if id then
		ProjectileService.Unclaim(id)
	end
end

function LandedHandler:Load()
	if started then return end
	started = true

	CollectionService:GetInstanceAddedSignal(LANDED.Tag):Connect(added)
	CollectionService:GetInstanceRemovedSignal(LANDED.Tag):Connect(removed)

	for _, landed in CollectionService:GetTagged(LANDED.Tag) do
		task.spawn(added, landed)
	end
end

return LandedHandler
