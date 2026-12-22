--[[@
	**Flesh**: a body lying in the world (a corpse); the living have their own hit effects
]]
local Paint = require("../Paint")
local Types = require("../Types")

local BLOOD = Color3.fromRGB(92, 12, 10)

return {
	Materials = {},
	Sound = "Sand",
	Depth = 1,
	Quiver = 0.5,

	Puffs = {
		{ Texture = Paint.Soft, Count = 6, Color = Paint.Shade(BLOOD), Size = Paint.Fade(0.2, 0.1), Transparency = Paint.Fade(0.1, 0.2, 1), Life = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(5, 14), Drag = 1.5, Spread = 34, Fall = 60, Glow = 0, Bright = 1, Facing = Enum.ParticleOrientation.VelocityParallel, Squash = Paint.Fade(1, 0.5) },
	},
} :: Types.Surface
