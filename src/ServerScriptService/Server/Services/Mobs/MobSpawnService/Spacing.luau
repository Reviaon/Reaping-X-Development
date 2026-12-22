local Types = require("./Types")

local Spacing = {}

local function gap(name: string, wanted: Types.Wanted): number
	local population = wanted[name]

	return population and population.Apart or 0
end

function Spacing.Others(name: string, wanted: Types.Wanted, groups: { [Types.Group]: boolean }, mobs: { [any]: any }): { Types.Other }
	local list: { Types.Other } = {}
	local own = gap(name, wanted)

	local function add(other: string, point: Vector3)
		if other == name then return end

		table.insert(list, { X = point.X, Z = point.Z, Gap = math.max(own, gap(other, wanted)) })
	end

	for group in groups do
		add(group.Name, group.Anchor)
	end

	for mob in mobs do
		if not mob.Dead then
			add(mob.Name, mob.Root.Position)
		end
	end

	return list
end

function Spacing.Clear(spot: Vector3, others: { Types.Other }): boolean
	for _, other in others do
		local x, z = spot.X - other.X, spot.Z - other.Z

		if x * x + z * z < other.Gap * other.Gap then return false end
	end

	return true
end

return Spacing
