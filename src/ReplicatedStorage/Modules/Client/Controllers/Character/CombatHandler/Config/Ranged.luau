--[[@
	**Ranged**: which weapons shoot or get thrown, and how each handles
	- **Styles:** a weapon's settings live under one of these keys, and that key picks its style (`ProjectileAttackComponent/Styles/<Style>`). A new way to launch something is a new key here and a new style
	- **`throw`** is filled in from `Defaults.Throw`, so a throwable only lists what differs; `throw = {}` takes every default
	  - `%s` in a default becomes the weapon's id, for its clips and sounds
	  - `thrown` (set here) is the weapon's id: its own mesh flies, and it leaves the thrower's hands
]]
local Defaults = require("./Defaults")

type Settings = { [string]: any }

local Ranged = {}

Ranged.Styles = {
	projectile = "Draw",
	throw = "Throw",
}

local function fill(own: any, default: any, weapon: string): any
	if typeof(default) == "string" then
		return if own == nil then (string.gsub(default, "%%s", weapon)) else own
	end

	if typeof(default) ~= "table" or (own ~= nil and typeof(own) ~= "table") then
		return if own == nil then default else own
	end

	local filled: { [any]: any } = if own then table.clone(own) else {}

	for key, value in default do
		filled[key] = fill(filled[key], value, weapon)
	end

	return filled
end

function Ranged.Prepare(weapon: string, data: any)
	if typeof(data) ~= "table" or typeof(data.throw) ~= "table" then return end

	local throw = fill(data.throw, Defaults.Throw, weapon)
	throw.thrown = weapon

	data.throw = throw
end

function Ranged.Of(data: any): (Settings?, string?)
	if typeof(data) ~= "table" then return nil, nil end

	for key, style in Ranged.Styles do
		if typeof(data[key]) == "table" then return data[key], style end
	end

	return nil, nil
end

return Ranged
