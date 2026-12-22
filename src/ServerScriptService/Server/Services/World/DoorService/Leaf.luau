local DoorTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors/Types")
local Doors = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors")

local Types = require("./Types")

local Leaf = {}

type Axis = { Vector: Vector3, Length: number }

local function face(part: BasePart): number
	local size = part.Size
	return size.X * size.Y * size.Z / math.max(math.min(size.X, size.Y, size.Z), 1e-3)
end

local function panelOf(model: Model): BasePart?
	local best: BasePart? = nil

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and (not best or face(part) > face(best)) then
			best = part
		end
	end

	return best
end

local function axes(part: BasePart): (Axis, Axis)
	local frame, size = part.CFrame, part.Size
	local list: { Axis } = {
		{ Vector = frame.XVector, Length = size.X },
		{ Vector = frame.YVector, Length = size.Y },
		{ Vector = frame.ZVector, Length = size.Z },
	}

	table.sort(list, function(a: Axis, b: Axis): boolean
		return math.abs(a.Vector.Y) > math.abs(b.Vector.Y)
	end)

	local up = list[1]
	local wide = if list[2].Length >= list[3].Length then list[2] else list[3]

	if up.Vector.Y < 0 then
		up = { Vector = -up.Vector, Length = up.Length }
	end

	return up, wide
end

local function middle(model: Model, name: string): Vector3?
	local sum, count = Vector3.zero, 0

	for _, child in model:GetChildren() do
		if child.Name == name and child:IsA("BasePart") then
			sum += child.Position
			count += 1
		end
	end

	return if count > 0 then sum / count else nil
end

function Leaf.new(model: Model, kind: DoorTypes.Kind): Types.Leaf?
	local panel = panelOf(model)
	local mark = middle(model, kind.Hinge.Toward or kind.Hinge.Away or "")

	if not panel or not mark then
		warn(`[DoorService] {model:GetFullName()} has nothing to find its hinge by`)
		return nil
	end

	local up, wide = axes(panel)
	local side = math.sign((mark - panel.Position):Dot(wide.Vector))

	if kind.Hinge.Away then
		side = -side
	end

	if side == 0 then return nil end

	local toward = wide.Vector * side

	return {
		Model = model,
		Kind = kind,
		Hinge = CFrame.fromMatrix(panel.Position + toward * wide.Length / 2, up.Vector:Cross(toward), up.Vector, toward),
		Width = wide.Length,
		Height = up.Length,
		Angle = 0,
		Swings = 0,
		Groups = {},
	}
end

function Leaf.Parts(leaf: Types.Leaf): { BasePart }
	local parts: { BasePart } = {}

	for _, part in leaf.Model:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute(Doors.Config.Attributes.Shut) ~= nil then
			table.insert(parts, part)
		end
	end

	return parts
end

function Leaf.Side(leaf: Types.Leaf, point: Vector3): number
	return if leaf.Hinge:PointToObjectSpace(point).X >= 0 then 1 else -1
end

return Leaf
