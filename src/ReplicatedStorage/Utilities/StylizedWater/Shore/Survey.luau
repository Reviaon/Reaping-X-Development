--[[@
	**Survey**: measures what stands in a lake, so its water can be drawn clear.
	- **Run on the server** (the whole map is there, clients stream only part of it); the result is one string, kept on the lake's part as the attribute `Config.ShoreAttribute` and read back by `Shore/Map`.
	- **Each cell** holds the water's depth, or 0 where something solid breaks the surface.
	- **Each edge** between a solid and an open cell holds how far along it the bank stands, found by a level ray, so foam hugs the bank more closely than the cells are wide.
]]

local Format = require("./Format")
local Surface = require("../Geometry/Surface")
local Types = require("../Types")

local Survey = {}

local function firstSeen(origin: Vector3, direction: Vector3, params: RaycastParams, settings: Types.SurveySettings): RaycastResult?
	local from, left = origin, direction

	for _ = 1, settings.Skips do
		local hit = workspace:Raycast(from, left, params)
		if not hit then return nil end
		if hit.Instance.Transparency < settings.Hidden then return hit end

		local moved = hit.Position - from + direction.Unit * 0.05
		from += moved
		left -= moved

		if left:Dot(direction) <= 0 then return nil end
	end

	return nil
end

function Survey.Run(part: BasePart, root: Instance, settings: Types.SurveySettings): string
	local surface = Surface.FromPart(part, 0)
	local countX = math.ceil(surface.SizeX / settings.Cell) + 1
	local countZ = math.ceil(surface.SizeZ / settings.Cell) + 1
	local stepX, stepZ = surface.SizeX / (countX - 1), surface.SizeZ / (countZ - 1)
	local depths = buffer.create(countX * countZ)
	local spent = os.clock()

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	params.RespectCanCollide = true

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { root }
	overlap.RespectCanCollide = true
	overlap.MaxParts = 1

	local probe = Instance.new("Part")
	probe.Size = Vector3.one * settings.Probe

	local function rest()
		if os.clock() - spent > settings.Budget then
			task.wait()
			spent = os.clock()
		end
	end

	local function at(x: number, z: number, y: number): Vector3
		return surface.CFrame:PointToWorldSpace(Vector3.new(x * stepX - surface.SizeX / 2, y, z * stepZ - surface.SizeZ / 2))
	end

	for z = 0, countZ - 1 do
		for x = 0, countX - 1 do
			local hit = firstSeen(at(x, z, settings.Above), Vector3.yAxis * -(settings.Above + settings.Reach), params, settings)
			local depth = if hit then at(x, z, 0).Y - hit.Position.Y else settings.Reach
			local solid = depth < settings.Least

			if not solid then
				probe.CFrame = CFrame.new(at(x, z, 0))
				solid = #workspace:GetPartsInPart(probe, overlap) > 0
			end

			buffer.writeu8(depths, z * countX + x, if solid then 0 else Format.Pack(depth))
			rest()
		end
	end

	probe:Destroy()

	local cuts: { [number]: number } = {}

	Format.Crossings(countX, countZ, function(index)
		return buffer.readu8(depths, index) == 0
	end, function(key, x, z, axis)
		local step = Format.Axes[axis]
		local first, second = at(x, z, 0), at(x + step[1], z + step[2], 0)
		local fromFirst = buffer.readu8(depths, z * countX + x) ~= 0
		local origin, goal = if fromFirst then first else second, if fromFirst then second else first
		local hit = firstSeen(origin, goal - origin, params, settings)
		local share = if hit then (hit.Position - origin).Magnitude / (goal - origin).Magnitude else 0.5

		cuts[key] = if fromFirst then share else 1 - share
		rest()
	end)

	return Format.Encode(countX, countZ, depths, cuts)
end

return Survey
