--!native
local Config = require("./Config")
local Poses = require("./Poses")
local Shape = require("./Shape")
local Sheet = require("./Sheet")
local Tint = require("./Tint")
local Types = require("./Types")

local Slash = {}

local LENS = { 0, 0.8, 1, 0.75, 0 }

local rng = Random.new()

local function pick(range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

local function lengthOf(frames: { CFrame }, point: Vector3): number
	local length = 0

	for sample = 2, #frames do
		length += (frames[sample] * point - frames[sample - 1] * point).Magnitude
	end

	return length
end

local function along(frames: { CFrame }, share: number): CFrame
	local last = #frames - 1
	local at = math.clamp(share, 0, 1) * last
	local whole = math.min(math.floor(at), last - 1)

	return frames[whole + 1]:Lerp(frames[whole + 2], at - whole)
end

local function sliver(patch: Types.Patch, strip: number, frames: { CFrame }, from: number, to: number, middle: Vector3, high: Vector3, broad: Vector3)
	for station, tall in LENS do
		local frame = along(frames, from + (to - from) * (station - 1) / (#LENS - 1))
		Sheet.Ring(patch, strip, station, frame, middle, high * tall, broad * (0.35 + 0.65 * tall))
	end
end

local function crescent(patch: Types.Patch, first: number, frames: { CFrame }, arc: Types.Arc, middle: Vector3, high: Vector3, broad: Vector3)
	local mesh = Config.Mesh
	local spans = mesh.Patches * (mesh.Stations - 1)

	for part = 1, mesh.Patches do
		for station = 1, mesh.Stations do
			local share = ((part - 1) * (mesh.Stations - 1) + station - 1) / spans
			local thick = math.sin(math.pi * share ^ 1.4)
			local frame = along(frames, arc.From + (arc.To - arc.From) * share)

			Sheet.Ring(patch, first + part, station, frame, middle, high * thick, broad * thick)
		end
	end
end

local function headingOf(frames: { CFrame }, tip: Vector3): Vector3?
	local now = frames[#frames]
	local moved = now * tip - frames[1] * tip

	return if moved.Magnitude > 0.1 then now:VectorToObjectSpace(moved).Unit else nil
end

function Slash.Draw(sheet: Types.Sheet, poses: { Types.Pose }, rig: Types.Rig, index: number, most: number, travel: boolean?): boolean
	local limb, settings, mesh = rig.Limbs[index], Config.Slash, Config.Mesh
	local patch = sheet.Patches[index]
	local frames = table.create(settings.Samples)
	local shade = settings.Shade
	local tip = Vector3.new(0, -limb.Half.Y, 0)
	local back = Poses.Stroke(poses, rig, index, tip, most, travel)

	for sample = 1, settings.Samples do
		frames[sample] = Poses.At(poses, rig, index, back * (1 - (sample - 1) / (settings.Samples - 1)), travel)
	end

	local swing = limb.Swing
	local way = if swing and not travel then swing.Way else headingOf(frames, tip)
	if not way then return false end

	local tall, wide = Shape.Axes(way, limb.Half)
	local endOn = travel and math.abs(way.Y) > 0.75

	local centres, sizes = {}, {}

	for part = 1, mesh.Patches do
		centres[part] = (part - 0.5) / mesh.Patches + pick(settings.Shift)
		sizes[part] = pick(settings.Half) * (settings.Old + (1 - settings.Old) * part / mesh.Patches)
	end

	Sheet.Fold(patch, 1)

	for number, arc in settings.Arcs do
		local first = (number - 1) * mesh.Patches
		local color = Tint.At(limb, way, tall * -math.min(arc.Out, 1), pick(shade))

		crescent(patch, first, frames, arc, tall * -arc.Out, tall.Unit * arc.Thick / 2, wide * arc.Wide)

		for part = 1, mesh.Patches do
			Sheet.Tone(patch, first + part, color)
		end
	end

	local rows = mesh.Rows - #settings.Arcs

	for row = 1, rows do
		local middle = tall * ((row * 2 - 1) / rows - 1)
		local length = math.max(lengthOf(frames, middle), 0.05)

		for part = 1, mesh.Patches do
			if rng:NextNumber() < settings.Gap then continue end

			local strip = (row + #settings.Arcs - 1) * mesh.Patches + part
			local centre = centres[part] + (if endOn then rng:NextNumber(-0.5, 0.5) / mesh.Patches else 0)
			local from = centre - sizes[part] * pick(settings.Ragged) / length
			local to = centre + sizes[part] * pick(settings.Ragged) / length
			local broad = pick(settings.Wide)
			local aside = wide * (rng:NextNumber(-1, 1) * (1 - broad))

			sliver(patch, strip, frames, from, to, middle + aside, tall * (pick(settings.Fill) / rows), wide * broad)

			local spot = if endOn then middle + Vector3.yAxis * limb.Half.Y * rng:NextNumber(-1, 1) else middle
			Sheet.Tone(patch, strip, Tint.At(limb, if endOn then Vector3.zAxis else way, spot, pick(shade)))
		end
	end

	return true
end

return Slash
