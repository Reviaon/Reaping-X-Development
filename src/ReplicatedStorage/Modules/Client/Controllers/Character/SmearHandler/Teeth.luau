--!native
local Config = require("./Config")
local Poses = require("./Poses")
local Shape = require("./Shape")
local Sheet = require("./Sheet")
local Tint = require("./Tint")
local Types = require("./Types")

local Teeth = {}

local rng = Random.new()

local function pick(range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

local function sideOn(limb: Types.Limb, way: Vector3): boolean
	local camera = workspace.CurrentCamera
	if not camera then return true end

	local view = (limb.Part.Position - camera.CFrame.Position).Unit

	return math.abs(limb.Part.CFrame:VectorToWorldSpace(way):Dot(view)) <= Config.Teeth.SideOn
end

function Teeth.Stale(limb: Types.Limb, move: Types.Move, clock: number): boolean
	local teeth = limb.Teeth
	if not teeth then return true end

	return if move.Calm then teeth.Swing ~= limb.Swing else clock - teeth.Clock >= Config.Teeth.Every
end

function Teeth.Roll(limb: Types.Limb, move: Types.Move, clock: number)
	local swing, settings = limb.Swing, Config.Teeth
	if not swing then return end

	local floor = move.Floor or Config.Floor
	local strength = math.clamp((limb.Speed - floor) / settings.Full, settings.Least, 1) * settings.Long
	local lengths, shades = {}, {}

	if move.Calm and not sideOn(limb, swing.Way) then
		strength = 0
	end

	for row = 1, if strength > 0 then Config.Mesh.Rows else 0 do
		lengths[row] = strength * pick(settings.Uneven) * (1 - (row - 0.5) / Config.Mesh.Rows) ^ settings.Lean
		shades[row] = if move.Calm then 1 else pick(settings.Shade)
	end

	limb.Teeth = { Clock = clock, Way = swing.Way, Swing = swing, Lengths = lengths, Shades = shades }
end

function Teeth.Draw(sheet: Types.Sheet, poses: { Types.Pose }, rig: Types.Rig, index: number)
	local limb, mesh, settings = rig.Limbs[index], Config.Mesh, Config.Teeth
	local teeth = limb.Teeth
	if not teeth then return end

	local patch = sheet.Patches[index]
	local frame = Poses.At(poses, rig, index, 0)
	local tall, wide = Shape.Axes(teeth.Way, limb.Half)
	local root = Shape.Depth(teeth.Way, limb.Half) + Config.Skin - settings.Sunk
	local high = tall / mesh.Rows

	for row, length in teeth.Lengths do
		local middle = tall * ((row * 2 - 1) / mesh.Rows - 1)

		for station = 1, mesh.Stations do
			local share = (station - 1) / (mesh.Stations - 1)
			local out = teeth.Way * -(root + (length + settings.Sunk) * share)

			Sheet.Ring(patch, row, station, frame, middle + out, high * (1 - share), -wide * (1 - share * settings.Point), -teeth.Way)
		end

		Sheet.Tone(patch, row, Tint.At(limb, teeth.Way, middle, teeth.Shades[row]))
	end

	Sheet.Fold(patch, #teeth.Lengths + 1)
end

return Teeth
