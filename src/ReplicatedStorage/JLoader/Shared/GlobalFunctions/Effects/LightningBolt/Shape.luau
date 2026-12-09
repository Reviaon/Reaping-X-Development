local Types = require("./Types")

local Shape = {}

local TURN = CFrame.lookAt(Vector3.zero, Vector3.xAxis):Inverse()
local OFFSET = math.cos(math.rad(90))
local TAU = math.pi * 2

function Shape.Curve(t: number, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3): Vector3
	local u = 1 - t

	return p0 * u ^ 3 + p1 * 3 * t * u ^ 2 + p2 * 3 * u * t ^ 2 + p3 * t ^ 3
end

local function pulse(along: number, passed: number, speed: number, length: number, fade: number, least: number, most: number): number
	return math.clamp(length / (2 * fade) - math.abs((along - passed * speed + 0.5 * length) / fade), least, most)
end

local function extrude(along: number): number
	return math.exp(-5000 * (along - 0.5) ^ 10)
end

local function between(x: number, y: number, z: number, least: number, most: number): number
	return least + (most - least) * (math.noise(x, y, z) + 0.5)
end

local function place(bolt: Types.Bolt, part: BasePart, along: number, passed: number, grain: number, from: Vector3, to: Vector3)
	local opacity = pulse(along, passed, bolt.PulseSpeed, bolt.PulseLength, bolt.FadeLength, 1 - bolt.MaxTransparency, 1 - bolt.MinTransparency)
	local thickness = bolt.Thickness * grain * opacity
	local count = #bolt._Parts
	local edge = 1 - bolt.ContractFrom
	local band = 1 / (count * bolt.FadeLength)

	if thickness <= 0 then
		opacity = 0
	end

	if opacity > edge then
		part.Size = Vector3.new((to - from).Magnitude, thickness, thickness)
		part.CFrame = CFrame.lookAt((from + to) * 0.5, to) * TURN
		part.Transparency = 1 - opacity
	elseif opacity > edge - band then
		local ahead = if along < passed * bolt.PulseSpeed - 0.5 * bolt.PulseLength then 1 else -1
		local shrink = (1 - (opacity - (edge - band)) * count * bolt.FadeLength) * ahead
		local kept = 1 - math.abs(shrink)

		part.Size = Vector3.new(kept * (to - from).Magnitude, thickness, thickness)
		part.CFrame = CFrame.lookAt(from + (to - from) * (math.max(0, shrink) + 0.5 * kept), to) * TURN
		part.Transparency = 1 - opacity
	else
		part.Transparency = 1
	end
end

local function tint(bolt: Types.Bolt, part: BasePart, along: number, passed: number)
	local color = bolt.Color

	if typeof(color) == "Color3" then
		if part.Color ~= color then
			part.Color = color
		end

		return
	end

	local t = (bolt._Seed + along - passed * bolt.ColorSpeed) % 1
	local keys = color.Keypoints

	for index = 1, #keys - 1 do
		local a, b = keys[index], keys[index + 1]

		if a.Time < t and t < b.Time then
			part.Color = a.Value:Lerp(b.Value, (t - a.Time) / (b.Time - a.Time))
			return
		end
	end
end

function Shape.Hide(bolt: Types.Bolt)
	for _, part in bolt._Parts do
		part.Transparency = 1
	end
end

function Shape.Draw(bolt: Types.Bolt, now: number): boolean
	local passed = now - bolt.Started
	if passed >= (bolt.PulseLength + 1) / bolt.PulseSpeed then return false end

	local parts = bolt._Parts
	local count = #parts
	local seed = bolt._Seed
	local speed, frequency = bolt.AnimationSpeed, bolt.Frequency

	local p0, p3 = bolt.From.WorldPosition, bolt.To.WorldPosition
	local p1 = p0 + bolt.From.WorldAxis * bolt.Curve0
	local p2 = p3 - bolt.To.WorldAxis * bolt.Curve1

	local previous = p0
	local last = p0

	for index = 1, count do
		local along = index / count
		local input = speed * -passed + frequency * 10 * along - 0.2 + seed * 4
		local input2 = 5 * ((speed * 0.01 * -passed) / 10 + frequency * along) + seed * 4

		local twist = between(5 * input, 1.5, input2, 0, 0.1 * TAU) + between(0.5 * input, 1.5, 0.1 * input2, 0, 0.9 * TAU)
		local stray = between(3.4, input2, input, bolt.MinRadius, bolt.MaxRadius) * extrude(along)
		local grain = between(2.3, input2, input, bolt.MinThickness, bolt.MaxThickness)
		local tilt = math.acos(math.clamp(between(input2, input, 2.7, OFFSET, 1), -1, 1))

		local point = Shape.Curve(along, p0, p1, p2, p3)
		local nextPoint = if index ~= count
			then (CFrame.lookAt(last, point) * CFrame.Angles(0, 0, twist) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, 0, -stray)).Position
			else point

		place(bolt, parts[index], along, passed, grain, previous, nextPoint)
		tint(bolt, parts[index], along, passed)

		previous, last = nextPoint, point
	end

	return true
end

return Shape
