local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Shore = require("./Shore")
local Splash = require("./Splash")
local Types = require("../Types")

local Spray = {}

local credit = 0
local listed: { Types.SurfSegment } = {}
local weights: { number } = {}
local total = 0
local listedAt = -math.huge

local function pick(range: NumberRange): number
	return range.Min + math.random() * (range.Max - range.Min)
end

local function refresh(focus: Vector3, wind: Vector3, settings: Types.SurfSettings)
	local spray = settings.Spray

	listed = Shore.Segments(focus, spray.Range, settings)
	table.clear(weights)
	total = 0

	for index, segment in listed do
		local weight = math.max(-segment.Normal:Dot(wind), 0) ^ spray.Facing * segment.Length

		weights[index] = weight
		total += weight
	end
end

local function chosen(): Types.SurfSegment?
	local roll = math.random() * total

	for index, weight in weights do
		roll -= weight

		if roll <= 0 then return listed[index] end
	end

	return listed[#listed]
end

local function ripples(segment: Types.SurfSegment, spray: Types.SurfSpray)
	if spray.Ripple == "" then return end

	local count = math.max(math.round(segment.Length / spray.RippleEvery), 1)

	for index = 1, count do
		local along = ((index - 0.5) / count - 0.5) * segment.Length
		local at = segment.Centre + segment.Tangent * along + segment.Normal * spray.Offset

		Jloader.GlobalFunctions.Ripples.Emit(spray.Ripple, at, segment.Normal, { Scale = pick(spray.RippleScale) })
	end
end

function Spray.Step(deltaTime: number, strength: number, focus: Vector3, wind: Vector3, settings: Types.SurfSettings)
	local spray = settings.Spray
	local now = os.clock()

	if now - listedAt >= spray.Refresh then
		listedAt = now
		refresh(focus, wind, settings)
	end

	if total <= 0 or strength <= 0 then
		credit = 0
		return
	end

	credit = math.min(credit + total * spray.Rate * strength * deltaTime, spray.Burst)

	while credit >= 1 do
		credit -= 1

		local segment = chosen()
		if not segment then break end

		if Splash.Play(segment, settings) then
			ripples(segment, spray)
		end
	end
end

function Spray.Reset()
	credit = 0
	total = 0
	listedAt = -math.huge
	table.clear(listed)
	table.clear(weights)
	Splash.Clear()
end

return Spray
