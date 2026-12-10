local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")

local Types = require("./Types")

type Pool = Types.Pool

local Ammo = {}

local ATTRIBUTES = AmmoService.Config.Attributes
local pools: { [Player]: Pool } = {}

function Ammo.Of(player: Player): Pool?
	return pools[player]
end

function Ammo.Equip(player: Player, capacity: number): Pool
	local pool = pools[player]

	if not pool then
		pool = { Count = capacity, Capacity = capacity, Drawn = 0, Nocked = true, Reloading = false }
		pools[player] = pool
	end

	pool.Capacity = capacity
	pool.Count = math.min(pool.Count, capacity)

	return pool
end

function Ammo.Forget(player: Player)
	pools[player] = nil
end

function Ammo.Publish(character: Model, pool: Pool)
	character:SetAttribute(ATTRIBUTES.Capacity, pool.Capacity)
	character:SetAttribute(ATTRIBUTES.Count, pool.Count)
	character:SetAttribute(ATTRIBUTES.Drawn, pool.Drawn)
	character:SetAttribute(ATTRIBUTES.Nocked, pool.Nocked)
end

function Ammo.Hide(character: Model)
	character:SetAttribute(ATTRIBUTES.Capacity, nil)
	character:SetAttribute(ATTRIBUTES.Count, nil)
end

function Ammo.Loose(pool: Pool): boolean
	if not pool.Nocked then return false end

	pool.Nocked = false
	return true
end

function Ammo.Nock(pool: Pool): boolean
	if pool.Nocked or pool.Count <= 0 then return false end

	pool.Count -= 1
	pool.Drawn += 1
	pool.Nocked = true

	return true
end

function Ammo.Add(pool: Pool): boolean
	if pool.Count >= pool.Capacity then return false end

	pool.Count += 1
	return true
end

return Ammo
