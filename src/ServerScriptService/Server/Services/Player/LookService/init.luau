local Players = game:GetService("Players")
local Jloader = require("@game/ReplicatedStorage/JLoader")

local LookService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "Look" },
	},
})

local Config = require("@self/Config")
local Shared = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/LookHandler/Config")

local lastLook: { [Player]: number } = {}

local function valid(value): boolean
	return typeof(value) == "number" and value == value and math.abs(value) ~= math.huge
end

function LookService:HandleLook(player: Player, yaw, pitch)
	local character = player and player.Character
	if not character or not valid(yaw) or not valid(pitch) then return end

	local now = os.clock()
	if lastLook[player] and now - lastLook[player] < Config.Cooldown then return end

	lastLook[player] = now

	character:SetAttribute(Shared.Attribute, Vector2.new(
		math.clamp(math.round(yaw), -180, 180),
		math.clamp(math.round(pitch), -Config.MaxPitch, Config.MaxPitch)
	))
end

function LookService:Init()
	self.Look:Connect(function(player, ...)
		self:HandleLook(player, ...)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastLook[player] = nil
	end)
end

return LookService
