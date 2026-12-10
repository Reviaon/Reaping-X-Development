local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("../../Config")
local Flatten = require("../Flatten")
local Types = require("../../Types")

local Field = {}

Field.Blades = {} :: { [BasePart]: Types.Blade }
Field.Cells = {} :: { [Vector3]: { Types.Blade } }

local Trampling = EnvironmentLibrary.Trample

function Field.CellOf(x: number, z: number): Vector3
	return Vector3.new(math.floor(x / Config.Grass.Cell), 0, math.floor(z / Config.Grass.Cell))
end

function Field.Add(part: Instance)
	if not part:IsA("BasePart") or Field.Blades[part] or not part:IsDescendantOf(workspace) then return end

	local rest = part.CFrame
	local base = Vector3.new(rest.X, rest.Y - part.Size.Y / 2, rest.Z)
	local key = Field.CellOf(base.X, base.Z)
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	local blade: Types.Blade = {
		Part = part,
		Rest = rest,
		Base = base,
		Local = CFrame.new(base):ToObjectSpace(rest),
		Phase = math.random() * math.pi * 2,
		Bend = 0.75 + math.random() * 0.5,
		Key = key,
		PushX = 0,
		PushZ = 0,
		ShownX = 0,
		ShownZ = 0,
		Size = part.Size,
		Turn = rest.Rotation,
		Look = look,
		Tint = if look then look.Color else part.Color,
		Squash = 0,
		Since = 0,
		Watching = nil,
	}

	if not Config.Grass.Shadows then
		part.CastShadow = false
	end

	Field.Blades[part] = blade
	Field.Cells[key] = Field.Cells[key] or {}
	table.insert(Field.Cells[key], blade)
	Flatten.Watch(blade)
end

function Field.Remove(part: Instance): { Types.Blade }?
	if not part:IsA("BasePart") then return nil end

	local blade = Field.Blades[part]
	if not blade then return nil end

	Field.Blades[part] = nil
	Flatten.Forget(blade)

	local list = Field.Cells[blade.Key]
	local index = list and table.find(list, blade)

	if list and index then
		list[index] = list[#list]
		list[#list] = nil

		if #list == 0 then
			Field.Cells[blade.Key] = nil
			return list
		end
	end

	return nil
end

function Field.Each(at: Vector3, reach: number, visit: (Types.Blade) -> ())
	local span = math.ceil(reach / Config.Grass.Cell)
	local centre = Field.CellOf(at.X, at.Z)

	for dx = -span, span do
		for dz = -span, span do
			for _, blade in Field.Cells[centre + Vector3.new(dx, 0, dz)] or {} do
				visit(blade)
			end
		end
	end
end

function Field.Touch(feet: Vector3): (boolean, boolean)
	local settings = Config.Grass
	local over, brushed = false, false
	local radius = settings.PushRadius

	Field.Each(feet, math.max(Trampling.Reach, radius), function(blade)
		if over then return end

		if EnvironmentLibrary.Over(blade.Base, blade.Turn, blade.Size, feet) then
			over = true
			return
		end

		local ox, oz = blade.Base.X - feet.X, blade.Base.Z - feet.Z

		if ox * ox + oz * oz <= radius * radius and math.abs(blade.Base.Y - feet.Y) <= settings.PushHeight then
			brushed = true
		end
	end)

	return over, brushed
end

return Field
