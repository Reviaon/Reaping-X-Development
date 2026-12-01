--[[@
	**Spots**: marker parts in the place, each holding one pickup (`Config.Spot`)
	- The marker is hidden while the game runs, and the pickup lies on its bottom face
	- Once its pickup is taken it stays empty, or refills after its `Respawn` seconds
	- Removing a marker removes its pickup, and one added while the game runs is filled too
]]
local CollectionService = game:GetService("CollectionService")

local Config = require("./Config")
local Types = require("./Types")

local Spots = {}

local SETTINGS = Config.Spot

local filled: { [BasePart]: PVInstance } = {}

local function detailsOf(spot: BasePart): Types.Details
	local details: Types.Details = spot:GetAttributes()

	details[SETTINGS.Kind] = nil
	details[SETTINGS.Item] = nil
	details[SETTINGS.Respawn] = nil

	return details
end

local function fill(spot: BasePart, place: Types.Place)
	if filled[spot] or not spot:IsDescendantOf(workspace) or not CollectionService:HasTag(spot, SETTINGS.Tag) then return end

	local kind, item = spot:GetAttribute(SETTINGS.Kind), spot:GetAttribute(SETTINGS.Item)

	if typeof(kind) ~= "string" or typeof(item) ~= "string" then
		warn(`[PickupService] {spot:GetFullName()} needs {SETTINGS.Kind} and {SETTINGS.Item} attributes`)
		return
	end

	local pickup = place(kind, item, spot.CFrame * CFrame.new(0, -spot.Size.Y / 2, 0), detailsOf(spot))
	if not pickup then return end

	filled[spot] = pickup

	pickup.Destroying:Once(function()
		if filled[spot] ~= pickup then return end
		filled[spot] = nil

		local respawn = spot:GetAttribute(SETTINGS.Respawn)

		if typeof(respawn) == "number" then
			task.delay(respawn, fill, spot, place)
		end
	end)
end

local function clear(spot: Instance)
	local pickup = filled[spot :: BasePart]
	if not pickup then return end

	filled[spot :: BasePart] = nil
	pickup:Destroy()
end

function Spots.Follow(place: Types.Place)
	local function added(spot: Instance)
		if not spot:IsA("BasePart") then
			warn(`[PickupService] {spot:GetFullName()} is tagged {SETTINGS.Tag} but isn't a part`)
			return
		end

		if not spot:IsDescendantOf(workspace) then return end

		spot.Transparency = 1
		spot.Anchored = true
		spot.CanCollide = false
		spot.CanQuery = false
		spot.CanTouch = false

		fill(spot, place)
	end

	CollectionService:GetInstanceAddedSignal(SETTINGS.Tag):Connect(added)
	CollectionService:GetInstanceRemovedSignal(SETTINGS.Tag):Connect(clear)

	for _, spot in CollectionService:GetTagged(SETTINGS.Tag) do
		task.spawn(added, spot)
	end
end

return Spots
