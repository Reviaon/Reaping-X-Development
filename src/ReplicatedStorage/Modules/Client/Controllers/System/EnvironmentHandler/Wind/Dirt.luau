local Lighting = game:GetService("Lighting")

local Field = require("../Foliage/Grass/Field")
local Floors = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/FootstepHandler/Surface/Ground")

local Config = require("./Config")
local Probe = require("./Probe")
local Types = require("./Types")

local Dirt = {}

local CORNERS = { Vector3.new(1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(-1, 0, -1) }

local rng = Random.new()
local live: { Types.Scuff } = {}
local idle: { Types.Scuff } = {}
local credit = 0

local function pick(range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

local function emitter(parent: Instance): ParticleEmitter
	local settings = Config.Dirt
	local puff = settings.Puff
	local made = Instance.new("ParticleEmitter")

	made.Texture = puff.Texture
	made.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	made.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	made.FlipbookFramerate = NumberRange.new(puff.Frames)
	made.Rate = puff.Rate
	made.Lifetime = puff.Life
	made.Speed = settings.Rise
	made.SpreadAngle = Vector2.new(settings.Spread, settings.Spread)
	made.EmissionDirection = Enum.NormalId.Top
	made.Shape = Enum.ParticleEmitterShape.Box
	made.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	made.Rotation = NumberRange.new(-180, 180)
	made.RotSpeed = NumberRange.new(-35, 35)
	made.Drag = settings.Drag
	made.WindAffectsDrag = true
	made.LightInfluence = settings.LightInfluence
	made.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, puff.Size.Min),
		NumberSequenceKeypoint.new(0.35, puff.Size.Min + (puff.Size.Max - puff.Size.Min) * 0.65),
		NumberSequenceKeypoint.new(1, puff.Size.Max),
	})
	made.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(puff.Swell, puff.Clearest),
		NumberSequenceKeypoint.new(0.5, puff.Clearest + (1 - puff.Clearest) * 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	made.Enabled = false
	made.Parent = parent

	return made
end

local function build(): Types.Scuff
	local patch = Probe.Host("WindDirt")
	patch.Size = Config.Dirt.Patch

	return { Patch = patch, Emitter = emitter(patch), Age = 0, Life = 0, On = false }
end

local function switch(scuff: Types.Scuff, on: boolean)
	scuff.On = on
	scuff.Emitter.Enabled = on
end

local function sunlit(at: Vector3): number
	local sun = Lighting:GetSunDirection()
	local day = math.clamp(sun.Y * 4, 0, 1)

	return if day > 0 and Probe.Cast(at, sun * Config.Dirt.Shadow) then 0 else day
end

local function tint(hit: RaycastResult): Color3
	local settings = Config.Dirt
	local look = Floors.Look(hit)
	local _, _, bright = look:ToHSV()
	local hue, rich, full = look:Lerp(settings.Dry, settings.Tan):ToHSV()
	local value = math.min(math.clamp(bright * settings.Lift, settings.Least, 1), full)
		* (settings.Shade + (1 - settings.Shade) * sunlit(hit.Position + hit.Normal))

	return Color3.fromHSV(hue, rich * value, value)
end

local function grassy(at: Vector3): boolean
	local reach = Config.Dirt.Grass
	local found = false

	Field.Each(at, reach, function(blade)
		local off = blade.Base - at
		found = found or off.Magnitude <= reach
	end)

	return found
end

--@ Water that reaches any corner of the patch keeps the sand down, however dry its middle.
local function lapped(patch: CFrame): boolean
	local settings = Config.Dirt
	local ground = patch * CFrame.new(0, -settings.Height, 0)

	for _, corner in CORNERS do
		if Probe.Wet(ground * (settings.Patch / 2 * corner)) then return true end
	end

	return false
end

local function launch(air: Types.Air)
	local settings = Config.Dirt
	local floor = Probe.Spot(air, settings.Spots, 0, rng)
	local hit = floor and Probe.Bare(floor)
	if not hit or not settings.Loose[hit.Material] then return end
	if grassy(hit.Position) or Probe.Roofed(hit.Position + hit.Normal) then return end

	local along = air.Heading - hit.Normal * air.Heading:Dot(hit.Normal)
	local patch = CFrame.lookAlong(hit.Position + hit.Normal * settings.Height, along, hit.Normal)
	if lapped(patch) then return end

	local scuff = table.remove(idle) or build()

	scuff.Age = 0
	scuff.Life = pick(settings.Life)
	scuff.Patch.CFrame = patch
	scuff.Emitter.Color = ColorSequence.new(tint(hit))
	switch(scuff, true)
	table.insert(live, scuff)
end

function Dirt.Step(air: Types.Air, delta: number, blowing: boolean)
	local settings = Config.Dirt
	local lifting = 0

	for index = #live, 1, -1 do
		local scuff = live[index]
		scuff.Age += delta

		if scuff.On then
			lifting += 1

			if scuff.Age >= scuff.Life then
				switch(scuff, false)
			end
		elseif scuff.Age >= scuff.Life + settings.Linger then
			live[index] = live[#live]
			live[#live] = nil
			table.insert(idle, scuff)
		end
	end

	if not blowing then return end

	credit = math.min(credit + settings.Rate * air.Pace * delta, 2)

	if credit >= 1 then
		credit -= 1

		if lifting < settings.Most then
			launch(air)
		end
	end
end

function Dirt.Images(): { string }
	return { Config.Dirt.Puff.Texture }
end

function Dirt.Count(): number
	return #live
end

return Dirt
