--[[@
	**Puffs**: small one-shot particle bursts built from plain settings (`Types.PuffSettings`)
	- **`Make`** builds a list's emitters under an attachment, thrown out along its -Z. Ones marked `Flat` go under a second attachment instead, for marks that lie on the surface while the rest flies off it
	- **`Tint`** colours the ones marked `Tint` by what was struck
	- **`Emit`** lets each go once, at a share of its count
	- **`Longest`** is how long the slowest lasts, for pooling
]]
local Types = require("@self/Types")

export type PuffSettings = Types.PuffSettings
export type Puff = Types.Puff

local Puffs = {}

function Puffs.Make(list: { Types.PuffSettings }, parent: Instance, flat: Instance?): { Types.Puff }
	local puffs = {}

	for _, settings in list do
		local made = Instance.new("ParticleEmitter")
		made.Texture = settings.Texture
		made.Color = settings.Color
		made.Size = settings.Size
		made.Transparency = settings.Transparency
		made.Lifetime = settings.Life
		made.Speed = settings.Speed
		made.Drag = settings.Drag
		made.Acceleration = Vector3.yAxis * -(settings.Fall or 0)
		made.LightEmission = settings.Glow
		made.LightInfluence = 1 - settings.Glow
		made.Brightness = settings.Bright
		made.Orientation = settings.Facing or Enum.ParticleOrientation.FacingCamera
		made.Squash = settings.Squash or NumberSequence.new(0)
		made.Rotation = if settings.Facing == Enum.ParticleOrientation.VelocityParallel then NumberRange.new(0) else NumberRange.new(0, 360)
		made.ZOffset = settings.Front or 0
		made.SpreadAngle = Vector2.new(settings.Spread, settings.Spread)
		made.EmissionDirection = Enum.NormalId.Front
		made.Rate = 0
		made.Parent = if settings.Flat and flat then flat else parent

		table.insert(puffs, { Emitter = made, Count = settings.Count, Color = settings.Color, Tint = settings.Tint == true })
	end

	return puffs
end

function Puffs.Tint(puffs: { Types.Puff }, color: Color3)
	for _, puff in puffs do
		if not puff.Tint then continue end

		local keypoints = {}

		for _, keypoint in puff.Color.Keypoints do
			local base = keypoint.Value
			table.insert(keypoints, ColorSequenceKeypoint.new(keypoint.Time, Color3.new(base.R * color.R, base.G * color.G, base.B * color.B)))
		end

		puff.Emitter.Color = ColorSequence.new(keypoints)
	end
end

function Puffs.Emit(puffs: { Types.Puff }, share: number?)
	for _, puff in puffs do
		puff.Emitter:Emit(math.max(math.round(puff.Count * (share or 1)), 1))
	end
end

function Puffs.Longest(list: { Types.PuffSettings }): number
	local most = 0

	for _, settings in list do
		most = math.max(most, settings.Life.Max)
	end

	return most
end

return Puffs
