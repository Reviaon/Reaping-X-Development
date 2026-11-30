--[[@
	**QuiverHandler**: this client's side of the spent arrows lying in the world
	- **Hand-off:** when the server's arrow for a shot arrives, this client's own stuck copy of it goes, so there is only ever one
	- **Prompt:** hidden from this player while they wear no quiver or theirs is full
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local QuiverHandler = Jloader.CreateHandler({ Name = script.Name })

local AmmoService = Jloader.GlobalFunctions.AmmoService
local ProjectileService = Jloader.GlobalFunctions.ProjectileService

local PICKUP = AmmoService.Config.Pickup
local ATTRIBUTES = AmmoService.Config.Attributes
local TIMEOUT = 10

local started = false

local function shotOf(arrow: Instance): string?
	local id = arrow:GetAttribute(PICKUP.Shot)
	return if typeof(id) == "string" then id else nil
end

local function offer(arrow: Instance)
	local prompt = arrow:FindFirstChildWhichIsA("ProximityPrompt", true)

	if prompt then
		prompt.Enabled = AmmoService.CanTake(Players.LocalPlayer.Character)
	end
end

local function refresh()
	for _, arrow in CollectionService:GetTagged(PICKUP.Tag) do
		offer(arrow)
	end
end

local function added(arrow: Instance)
	local id = shotOf(arrow)

	if id then
		ProjectileService.Claim(id)
	end

	local anchor = arrow:WaitForChild(PICKUP.Anchor, TIMEOUT)

	if anchor and anchor:WaitForChild("ProximityPrompt", TIMEOUT) then
		offer(arrow)
	end
end

local function removed(arrow: Instance)
	local id = shotOf(arrow)

	if id then
		ProjectileService.Unclaim(id)
	end
end

local function watch(character: Model)
	character:GetAttributeChangedSignal(ATTRIBUTES.Count):Connect(refresh)
	character:GetAttributeChangedSignal(ATTRIBUTES.Capacity):Connect(refresh)
	refresh()
end

function QuiverHandler:Load()
	if started then return end
	started = true

	CollectionService:GetInstanceAddedSignal(PICKUP.Tag):Connect(added)
	CollectionService:GetInstanceRemovedSignal(PICKUP.Tag):Connect(removed)

	for _, arrow in CollectionService:GetTagged(PICKUP.Tag) do
		task.spawn(added, arrow)
	end

	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)

	if player.Character then
		watch(player.Character)
	end
end

return QuiverHandler
