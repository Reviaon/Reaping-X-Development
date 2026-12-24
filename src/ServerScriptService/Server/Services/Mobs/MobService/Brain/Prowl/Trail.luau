--[[@
	**Trail**: the ground the leader has just walked, which the rest of the pack walks after it
	- **Marked** every `STEP` studs by the leader, the last `KEPT` of them
	- **`Follow`** says where along it a wolf should head next, and how many studs it is behind its place (below 0, ahead of it: it waits and is never sent back)
]]
local Trail = {}

local STEP = 3
local KEPT = 50
local LOOK = 15
local LOST = 34

local function flat(a: Vector3, b: Vector3): Vector3
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z)
end

function Trail.Mark(crumbs: { Vector3 }, position: Vector3)
	local last = crumbs[#crumbs]
	if last and flat(position, last).Magnitude < STEP then return end

	table.insert(crumbs, position)

	if #crumbs > KEPT then
		table.remove(crumbs, 1)
	end
end

local function nearest(crumbs: { Vector3 }, from: Vector3): (number, number)
	local best, distance = 1, math.huge

	for index, crumb in crumbs do
		local away = flat(crumb, from).Magnitude

		if away <= distance then
			best, distance = index, away
		end
	end

	return best, distance
end

local function along(crumbs: { Vector3 }, from: number, lead: Vector3): number
	local total = flat(lead, crumbs[#crumbs]).Magnitude

	for index = from, #crumbs - 1 do
		total += flat(crumbs[index + 1], crumbs[index]).Magnitude
	end

	return total
end

function Trail.Follow(crumbs: { Vector3 }, lead: Vector3, from: Vector3, side: number, behind: number): (Vector3, number)
	if #crumbs == 0 then return lead, flat(lead, from).Magnitude - behind end

	local index, off = nearest(crumbs, from)
	local gap = along(crumbs, index, lead) - behind
	if off > LOST then return crumbs[index], gap + off end

	local ahead, travelled = index, 0

	while ahead < #crumbs and travelled < LOOK do
		travelled += flat(crumbs[ahead + 1], crumbs[ahead]).Magnitude
		ahead += 1
	end

	local point = crumbs[ahead]
	local direction = flat(if ahead < #crumbs then crumbs[ahead + 1] else lead, crumbs[math.max(ahead - 1, 1)])
	if direction.Magnitude < 1e-3 then return point, gap end

	return point + direction.Unit:Cross(Vector3.yAxis) * side, gap
end

return Trail
