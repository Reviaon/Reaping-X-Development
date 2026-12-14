--[[@
	**StealthService**: tells mobs who is sneaking, and players who is hidden in grass
	- **Report:** the client's crouch fires `ReportSneak(true/false)`; the server sets `Config.Attribute` on the character
	  - Its own attribute, not `IsCrouching`: that status is the client's and drives its walk speed, so the server never writes it
	  - A new body starts unflagged, so death and respawn clear it
	- **Read by mobs** (`MobService/Senses/Sight`): a sneaking player is only noticed within the mob's `sneak.notice`; further off it only confuses them, and attacking them still provokes
	- **Hidden in grass** (`Hide`): a sneaking player whose feet are inside a grass clump's footprint (`Config.Grass`, through `EnvironmentService:GrassCovering`) gets `Config.Stealthed`; the server decides it, so a client can't claim it
	  - Their own client fades them and shows the stealth icon; every other client hides them (`StealthHandler`)
	  - Going into hiding fires `Hidden(character)`: mobs hunting them from farther than their `sneak.lose` lose them (`MobService/Combat/Reactions/Hidden`)
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Hide = require("@self/Hide")

local StealthService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Remote = { "ReportSneak" } },
})

StealthService.Hidden = Jloader.GlobalFunctions.Signal.new()

function StealthService.Sneaking(character: Model?): boolean
	return character ~= nil and character:GetAttribute(Config.Attribute) == true
end

function StealthService:SetSneaking(character: Model, sneaking: boolean)
	character:SetAttribute(Config.Attribute, if sneaking then true else nil)
end

function StealthService.Stealthed(character: Model?): boolean
	return character ~= nil and character:GetAttribute(Config.Stealthed) == true
end

function StealthService:Init()
	task.spawn(Hide.Run, function(character: Model)
		self.Hidden:Fire(character)
	end)
	self.ReportSneak:Connect(function(player: Player, sneaking: unknown)
		if typeof(sneaking) ~= "boolean" then return end

		local character = player.Character
		if not character or not character:FindFirstChildOfClass("Humanoid") then return end

		self:SetSneaking(character, sneaking)
	end)
end

return StealthService
