--[[@
	**EffectService**: sends a visual to every client's `ClientEffects` as `{ Effect, Method?, Info, SkipSender? }`
	- **Server code** calls `SpawnVisual(player?, payload)` or fires `CreateVisual` itself; neither is checked
	- **Clients** may relay only what `Config` lists, on their own character or near it (`Relay`), at a limited rate (`Rate`). The payload is rebuilt from the listed fields, so nothing else a client sends reaches another player
	- **A new client effect** needs a line in `Config.Effects`, or its module dropped in a folder `Config.Folders` names. Studio warns once for each one refused
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local GlobalFunctions = Jloader.GlobalFunctions

local Rate = require("@self/Rate")
local Relay = require("@self/Relay")
local Types = require("@self/Types")

local EffectService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Remote = { "CreateVisual" } },
})

function EffectService:SpawnVisual(player: Player?, payload: Types.Payload)
	if player and payload.SkipSender then
		self.CreateVisual:FireExcept(player, payload)
	else
		self.CreateVisual:FireAll(payload)
	end
end

function EffectService:HandleRelay(player: Player, task: any, payload: any)
	if task ~= "SpawnVisual" or not Rate.Take(player) then return end

	local clean = Relay.Clean(player, payload)

	if clean then
		self:SpawnVisual(player, clean)
	end
end

function EffectService:Init()
	GlobalFunctions.ForgeVFX.init()

	self.CreateVisual:Connect(function(player, task, payload)
		self:HandleRelay(player, task, payload)
	end)

	Players.PlayerRemoving:Connect(Rate.Forget)
end

return EffectService
