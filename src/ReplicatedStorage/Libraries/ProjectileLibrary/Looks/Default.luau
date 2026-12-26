--[[@
	**Default look**: what any projectile's own look leaves out
	- **Colours** stay pale and unlit by themselves: a trail is disturbed air, not magic
]]
local Paint = require("../Paint")
local Types = require("../Types")

local AIR = Color3.fromRGB(236, 234, 226)

return {
	Trail = {
		At = 1, --@ Where along it the trail starts, from its point (0) to its tail (1)
		Layers = {
			{ Width = 0.1, Life = 0.16, Color = Paint.Shade(AIR), Transparency = Paint.Fade(0.5, 0.75, 1), Shape = Paint.Fade(1, 0.15), Glow = 0.1, Lit = 0.85 }, --@ The clean line it cuts
			{ Texture = Paint.Soft, Width = 0.8, Life = 0.45, Color = Paint.Shade(AIR), Transparency = Paint.Fade(0.82, 0.9, 1), Shape = Paint.Fade(0.4, 1), Glow = 0.05, Lit = 0.9 }, --@ Air left stirred behind it, wide and faint, so anyone can read where it came from
		},
	},

	Motion = {
		Balance = 0.4, --@ Share of its length back from the point that it turns about
		Spin = 1.5, --@ Turns a second about its own length
		Tumble = 0, --@ Turns a second end over end; the turns are rounded so it meets what it hits point first
		Sway = { Angle = 2, Rate = 7, Settle = 0.3 }, --@ Degrees it fishtails as it leaves, times a second, and seconds until a third of that is left
	},

	Quiver = { Angle = 3, Rate = 11, Settle = 0.13 }, --@ The same, about where it went in, once it sticks

	Whiz = { --@ Passing the player's own head
		Path = "Environment.Projectiles.ArrowWhiz",
		Within = 13, --@ Studs from their head
		Pitch = NumberRange.new(0.62, 0.8), --@ Drawn again each time
		Gain = 1,
	},

	Impact = {
		Sound = "Weapons.Bow.Impact", --@ The struck surface's `Sound` is added to this
		Pitch = NumberRange.new(0.8, 0.92),
		Gain = 1.1,
		Quiet = 0.5, --@ Share of that the gentlest strike is heard at,
		Full = 160, --@ and the studs a second into the surface it is heard in full from
		Scale = 1.2, --@ Times the debris a surface throws
	},
} :: Types.Look
