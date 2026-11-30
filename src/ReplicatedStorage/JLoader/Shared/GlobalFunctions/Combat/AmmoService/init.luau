--[[@
	**AmmoService**: reads a character's arrow count, on the server and on every client
	- **Written by** the server's `QuiverService`, as attributes (`Config.Attributes`); nothing here changes them
	- **Uncounted** characters (no quiver: NPCs, weapons without `projectile.quiver`) never run out
]]
local Config = require("@self/Config")

local AmmoService = { Config = Config }

local function number(character: Model?, name: string): number?
	local value = character and character:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

function AmmoService.Count(character: Model?): number?
	return number(character, Config.Attributes.Count)
end

function AmmoService.Drawn(character: Model?): number
	return number(character, Config.Attributes.Drawn) or 0
end

function AmmoService.Nocked(character: Model?): boolean
	return character == nil or character:GetAttribute(Config.Attributes.Nocked) ~= false
end

function AmmoService.CanDraw(character: Model?): boolean
	local count = AmmoService.Count(character)
	return count == nil or count > 0
end

function AmmoService.CanTake(character: Model?): boolean
	local count = AmmoService.Count(character)
	local capacity = number(character, Config.Attributes.Capacity)

	return count ~= nil and capacity ~= nil and count < capacity
end

function AmmoService.Slot(character: Model?, index: number): BasePart?
	local worn = character and character:FindFirstChild(Config.Worn)
	local part = worn and worn:FindFirstChild(Config.Slot .. index)

	return if part and part:IsA("BasePart") then part else nil
end

function AmmoService.ShotId(player: Player, localId: number): string
	return `{player.UserId}:{localId}`
end

return AmmoService
