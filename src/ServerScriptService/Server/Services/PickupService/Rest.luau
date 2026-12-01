--[[@
	**Rest**: lays a pickup flat on a surface, whatever axes it was modelled on
	- Its thinnest side faces up and its longest points the way the surface faces
	- It's held in place and nothing collides with it or touches it
]]
local Config = require("./Config")

local Rest = {}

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

local function still(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

function Rest.Bounds(instance: PVInstance): (CFrame, Vector3)
	if instance:IsA("Model") then return instance:GetBoundingBox() end
	if instance:IsA("BasePart") then return instance.CFrame, instance.Size end

	return instance:GetPivot(), Vector3.zero
end

function Rest.Still(instance: PVInstance)
	if instance:IsA("BasePart") then
		still(instance)
	end

	for _, part in instance:GetDescendants() do
		if part:IsA("BasePart") then
			still(part)
		end
	end
end

function Rest.Lay(instance: PVInstance, surface: CFrame)
	Rest.Still(instance)

	local bounds, size = Rest.Bounds(instance)
	local up, look, thickness = axesOf(size)
	local turn = CFrame.fromMatrix(Vector3.zero, look:Cross(up), up, -look)
	local centre = surface * CFrame.new(0, thickness / 2 + Config.Lift, 0) * turn:Inverse()

	instance:PivotTo(centre * bounds:ToObjectSpace(instance:GetPivot()))
end

return Rest
