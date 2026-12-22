local Paint = require("../Paint")
local Types = require("../Types")

local HOT = Color3.fromRGB(255, 244, 220)
local AMBER = Color3.fromRGB(255, 176, 84)
local EMBER = Color3.fromRGB(230, 92, 28)

return {
	Materials = { Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.CorrodedMetal, Enum.Material.Foil },
	Sound = "Rock",
	Heard = "Environment.Carrier.ProjectileHitMetal", --@ Played instead of the projectile's own sound for this surface
	Depth = 0.4,
	Quiver = 1.3,
	Skip = 24,

	Puffs = {
		{ Texture = Paint.Soft, Count = 1, Color = Paint.Shade(HOT, AMBER), Size = Paint.Fade(0.9, 0.3), Transparency = Paint.Fade(0.35, 1), Life = NumberRange.new(0.05, 0.07), Speed = NumberRange.new(0), Drag = 0, Spread = 0, Glow = 0.8, Bright = 1.2, Front = 0.3 },
		{ Texture = Paint.Soft, Count = 11, Color = Paint.Shade(HOT, AMBER, EMBER), Size = Paint.Fade(0.11, 0.08, 0.02), Transparency = Paint.Fade(0, 0, 1), Life = NumberRange.new(0.15, 0.45), Speed = NumberRange.new(14, 46), Drag = 1.8, Spread = 46, Fall = 85, Glow = 0.9, Bright = 2.6, Facing = Enum.ParticleOrientation.VelocityParallel, Squash = Paint.Fade(1.9, 0.9) },
	},
} :: Types.Surface
