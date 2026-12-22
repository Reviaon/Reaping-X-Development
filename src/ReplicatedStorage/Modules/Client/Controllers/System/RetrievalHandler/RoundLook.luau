local Types = require("./Types")

local GLOW = "rbxassetid://1075864321"
local STAR = "rbxassetid://12363771712"
local SHARDS = "rbxassetid://18356099314"
local RING = "rbxassetid://10176632695"
local SMOKE = "rbxassetid://18457829511"
local HAZE = "rbxasset://textures/particles/smoke_main.dds"

local function fade(...: number): NumberSequence
	local values = { ... }
	local keypoints = {}

	for index, value in values do
		table.insert(keypoints, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end

	return NumberSequence.new(keypoints)
end

local function shade(...: Color3): ColorSequence
	local values = { ... }
	local keypoints = {}

	for index, value in values do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end

	return ColorSequence.new(keypoints)
end

local WHITE = Color3.fromRGB(255, 252, 240)
local GOLD = Color3.fromRGB(255, 214, 120)
local AMBER = Color3.fromRGB(255, 150, 40)
local EMBER = Color3.fromRGB(255, 78, 16)
local COAL = Color3.fromRGB(120, 18, 6)

return {
	Streak = { --@ The round itself, in flight: soft streaks laid over each other, each from its tail up to the head, with a flare at the head and a light it carries
		Layers = {
			{ Texture = GLOW, Length = 24, Head = 2.8, Tail = 0.3, Color = shade(COAL, EMBER, AMBER), Transparency = fade(1, 0.8, 0.55), Glow = 0.8, Bright = 1.5 }, --@ Halo of heat round it
			{ Texture = GLOW, Length = 34, Head = 1.05, Tail = 0.1, Color = shade(EMBER, AMBER, GOLD), Transparency = fade(0.9, 0.3, 0), Glow = 0.7, Bright = 2.6 }, --@ The burning streak
			{ Texture = GLOW, Length = 13, Head = 0.5, Tail = 0.05, Color = shade(GOLD, WHITE, WHITE), Transparency = fade(0.5, 0, 0), Glow = 1, Bright = 4.5 }, --@ White-hot needle
		},
		Flares = {
			{ Texture = GLOW, Size = 2.4, Color = AMBER, Transparency = 0.5, Glow = 0.8, Bright = 1.6 },
			{ Texture = STAR, Size = 1.6, Color = WHITE, Transparency = 0.1, Glow = 1, Bright = 2.8 },
		},
		Light = { Color = AMBER, Brightness = 0.35, Range = 11 }, --@ Lights whatever it streaks past
	},

	Wake = { --@ What hangs along its path from the muzzle to where it struck, each layer fading and spreading over its own life
		Rise = 1.1, --@ Studs a second it drifts up
		Layers = {
			{ Texture = GLOW, Life = 0.16, Width = { From = 0.46, To = 0.14 }, Color = shade(EMBER, AMBER), Transparency = 0.15, Glow = 0.9, Bright = 2.2 }, --@ The air still glowing
			{ Texture = GLOW, Life = 0.85, Width = { From = 0.16, To = 0.75 }, Color = shade(Color3.fromRGB(225, 228, 235), Color3.fromRGB(225, 228, 235)), Transparency = 0.2, Glow = 0.25, Bright = 1 }, --@ A clean thread of vapour
			{ Texture = HAZE, Every = 9, Life = 1.1, Width = { From = 0.35, To = 1.9 }, Color = shade(Color3.fromRGB(190, 194, 204), Color3.fromRGB(190, 194, 204)), Transparency = 0.72, Glow = 0.05, Bright = 1 }, --@ Which breaks up into wisps
		},
	},

	Muzzle = { --@ Out of the barrel, each round
		{ Texture = GLOW, Count = 1, Color = shade(AMBER, EMBER), Size = fade(5.6, 2.8), Transparency = fade(0.55, 1), Life = NumberRange.new(0.06, 0.08), Speed = NumberRange.new(0), Drag = 0, Spread = 0, Glow = 0.7, Bright = 1 }, --@ Bloom
		{ Texture = STAR, Count = 1, Color = shade(WHITE, GOLD), Size = fade(2, 3.8, 1), Transparency = fade(0.05, 0.3, 1), Life = NumberRange.new(0.045, 0.06), Speed = NumberRange.new(0), Drag = 0, Spread = 0, Glow = 1, Bright = 2.2, Front = 0.5 }, --@ Star
		{ Texture = GLOW, Count = 8, Color = shade(GOLD, AMBER, EMBER), Size = fade(0.6, 0.4, 0), Transparency = fade(0.1, 0.3, 1), Life = NumberRange.new(0.05, 0.1), Speed = NumberRange.new(30, 95), Drag = 3, Spread = 13, Glow = 0.9, Bright = 3, Facing = Enum.ParticleOrientation.VelocityParallel, Squash = fade(2.4, 1.4) }, --@ Tongues of flame
		{ Texture = RING, Count = 1, Color = shade(GOLD, AMBER), Size = fade(0.6, 3.6), Transparency = fade(0.35, 1), Life = NumberRange.new(0.1, 0.12), Speed = NumberRange.new(14), Drag = 0, Spread = 0, Glow = 0.7, Bright = 1.5, Facing = Enum.ParticleOrientation.VelocityPerpendicular }, --@ Blast ring
		{ Texture = GLOW, Count = 3, Color = shade(GOLD, AMBER, EMBER), Size = fade(0.16, 0.05), Transparency = fade(0, 0, 1), Life = NumberRange.new(0.15, 0.35), Speed = NumberRange.new(20, 55), Drag = 2, Spread = 28, Fall = 60, Glow = 1, Bright = 2.5, Facing = Enum.ParticleOrientation.VelocityParallel, Squash = fade(2.2, 1) }, --@ Sparks
		{ Texture = SMOKE, Count = 1, Color = shade(Color3.fromRGB(168, 166, 164), Color3.fromRGB(205, 205, 210)), Size = fade(0.8, 2.6, 4), Transparency = fade(0.72, 0.85, 1), Life = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(5, 11), Drag = 4, Spread = 14, Fall = -3, Glow = 0, Bright = 1 }, --@ Gun smoke
	},

	Impact = { --@ Where it strikes the world, thrown out from the surface
		Flash = { Color = AMBER, Brightness = 0.6, Range = 9, Life = 0.06 },
		Puffs = {
			{ Texture = GLOW, Count = 1, Color = shade(AMBER, EMBER), Size = fade(4.8, 1.8), Transparency = fade(0.45, 1), Life = NumberRange.new(0.08, 0.1), Speed = NumberRange.new(0), Drag = 0, Spread = 0, Glow = 0.7, Bright = 1, Front = 1 }, --@ Bloom
			{ Texture = STAR, Count = 1, Color = shade(WHITE, AMBER), Size = fade(3, 0.6), Transparency = fade(0.05, 0.6), Life = NumberRange.new(0.05, 0.07), Speed = NumberRange.new(0), Drag = 0, Spread = 0, Glow = 1, Bright = 2.5, Front = 1.2 }, --@ Star
			{ Texture = SHARDS, Count = 1, Color = shade(GOLD, EMBER), Size = fade(0.8, 5), Transparency = fade(0.1, 0.5, 1), Life = NumberRange.new(0.14, 0.18), Speed = NumberRange.new(0.05), Drag = 0, Spread = 0, Glow = 0.8, Bright = 2, Facing = Enum.ParticleOrientation.VelocityPerpendicular, Front = 0.3 }, --@ Shards of light along the surface
			{ Texture = GLOW, Count = 11, Color = shade(WHITE, GOLD, AMBER, EMBER), Size = fade(0.27, 0.18, 0.05), Transparency = fade(0, 0, 0.1, 1), Life = NumberRange.new(0.2, 0.65), Speed = NumberRange.new(16, 62), Drag = 1.6, Spread = 58, Fall = 95, Glow = 1, Bright = 4.5, Facing = Enum.ParticleOrientation.VelocityParallel, Squash = fade(2.6, 1.2) }, --@ Sparks
			{ Texture = GLOW, Count = 4, Color = shade(GOLD, EMBER, COAL), Size = fade(0.16, 0.12, 0), Transparency = fade(0, 0, 0.4), Life = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(5, 17), Drag = 2.5, Spread = 65, Fall = 9, Glow = 1, Bright = 3.2 }, --@ Embers left floating
			{ Texture = GLOW, Count = 1, Color = shade(Color3.fromRGB(16, 13, 12), Color3.fromRGB(16, 13, 12)), Size = fade(1.9, 2.1), Transparency = fade(0.15, 0.2, 0.45, 1), Life = NumberRange.new(4, 5), Speed = NumberRange.new(0.01), Drag = 0, Spread = 0, Glow = 0, Bright = 1, Facing = Enum.ParticleOrientation.VelocityPerpendicular, Front = 0.05 }, --@ Soot
			{ Texture = GLOW, Count = 1, Color = shade(GOLD, AMBER, EMBER, COAL), Size = fade(0.9, 0.7, 0.55), Transparency = fade(0, 0.15, 0.4, 1), Life = NumberRange.new(1.1, 1.6), Speed = NumberRange.new(0.01), Drag = 0, Spread = 0, Glow = 0.9, Bright = 2, Facing = Enum.ParticleOrientation.VelocityPerpendicular, Front = 0.1 }, --@ The scar it leaves, glowing as it cools
		},
	},
} :: Types.RoundLook
