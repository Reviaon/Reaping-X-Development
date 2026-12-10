local Config = require("../Config")

local Anchor = {}

function Anchor.Find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

function Anchor.Anchor(map: Instance): PVInstance?
	local anchor = Anchor.Find(map, Config.Anchor)
	return if anchor and anchor:IsA("PVInstance") then anchor else nil
end

function Anchor.Offset(map: Instance, slot: Instance?): Vector3
	local from = Anchor.Anchor(map)
	local to = slot and Anchor.Anchor(slot)
	if not from or not to then return Vector3.zero end

	local shift = to:GetPivot().Position - from:GetPivot().Position

	return Vector3.new(shift.X, 0, shift.Z)
end

function Anchor.Move(clone: Instance, offset: Vector3)
	if offset == Vector3.zero or not clone:IsA("PVInstance") then return end

	clone:PivotTo(clone:GetPivot() + offset)
end

return Anchor
