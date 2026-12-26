--[[@
	**Lay**: how a thing lies on a surface, whatever axes it was modelled on
	- **`Frame`** is where the middle of its bounds goes: its thinnest side faces up, and its longest points the way the surface faces
	- **`Surface`** is the surface a moving thing came to rest on, facing the way it was going
	- **Shared,** so a client's own copy of something thrown stops exactly where the server's real one will lie
]]
local Lay = { Lift = 0.05 } --@ Studs it sits off the surface

local AXES = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }

local function axesOf(size: Vector3): (Vector3, Vector3, number)
	local lengths = { size.X, size.Y, size.Z }
	local order = { 1, 2, 3 }

	table.sort(order, function(a: number, b: number): boolean
		if lengths[a] ~= lengths[b] then return lengths[a] < lengths[b] end
		return a < b
	end)

	return AXES[order[1]], AXES[order[3]], lengths[order[1]]
end

function Lay.Frame(size: Vector3, surface: CFrame): CFrame
	local up, look, thickness = axesOf(size)
	local turn = CFrame.fromMatrix(Vector3.zero, look:Cross(up), up, -look)

	return surface * CFrame.new(0, thickness / 2 + Lay.Lift, 0) * turn:Inverse()
end

function Lay.Surface(result: RaycastResult, heading: Vector3): CFrame
	local normal = result.Normal
	local along = heading - normal * heading:Dot(normal)

	if along.Magnitude < 1e-3 then
		along = normal:Cross(if math.abs(normal.X) < 0.9 then Vector3.xAxis else Vector3.zAxis)
	end

	return CFrame.lookAlong(result.Position, along.Unit, normal)
end

return Lay
