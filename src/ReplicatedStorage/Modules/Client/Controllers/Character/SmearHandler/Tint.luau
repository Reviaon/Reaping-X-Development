local Colours = require("./Colours")
local Config = require("./Config")
local Types = require("./Types")

local Tint = {}

local BANDS, COLUMNS = 12, 2
local WHOLE = 4 * BANDS * COLUMNS

local measured: { [string]: { Types.Cell } } = {}

local function cellsOf(id: string): { Types.Cell }?
	local text = Colours[id]
	if not text then return nil end

	local cells = measured[id]

	if not cells then
		cells = {}

		for hex in string.gmatch(text, "%S%S%S%S%S%S") do
			table.insert(cells, if hex == "......" then false else Color3.fromHex(hex))
		end

		measured[id] = cells
	end

	return cells
end

function Tint.Read(part: BasePart, worn: BasePart?): { Types.Cell }
	if not worn then return { false } end

	local authored = worn:GetAttribute(Config.Color.Attribute)
	if typeof(authored) == "Color3" then return { authored } end

	local id = worn:IsA("MeshPart") and string.match(worn.MeshId, "(%d+)%D*$")

	return id and cellsOf(id) or { worn.Color }
end

local function faceOf(x: number, z: number): number
	if math.abs(x) >= math.abs(z) then return if x > 0 then 0 else 1 end
	return if z > 0 then 2 else 3
end

local function sideOf(face: number, point: Vector3): number
	local across = if face == 0 then -point.Z elseif face == 1 then point.Z elseif face == 2 then point.X else -point.X
	return if across > 0 then 1 else 0
end

local function cellAt(limb: Types.Limb, way: Vector3, point: Vector3): Types.Cell
	local cells, half = limb.Cells, limb.Half
	if #cells == 1 then return cells[1] end

	local upright = math.abs(way.Y) > 0.75
	local face = if upright then faceOf(point.X / half.X, point.Z / half.Z) else faceOf(-way.X, -way.Z)
	local high = if upright then -math.sign(way.Y) else point.Y / half.Y
	local band = math.clamp(math.floor((1 - high) / 2 * BANDS), 0, BANDS - 1)

	return if #cells < WHOLE then cells[math.min(band + 1, #cells)] else cells[(face * BANDS + band) * COLUMNS + sideOf(face, point) + 1]
end

function Tint.At(limb: Types.Limb, way: Vector3, point: Vector3, shade: number): Color3
	local color = cellAt(limb, way, point) or limb.Skin
	local lift = math.min(shade, 1 / math.max(color.R, color.G, color.B, 0.01))

	return Color3.new(color.R * lift, color.G * lift, color.B * lift)
end

return Tint
