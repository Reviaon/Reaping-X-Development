local Types = require("./Types")

local Config: Types.Config = {
	Palette = { --@ The only colours the drawn interface uses
		Bone = Color3.fromRGB(244, 242, 238),
		White = Color3.new(1, 1, 1), --@ For a picture that already has its own bone tone
		Blood = Color3.fromRGB(232, 48, 44), --@ Only where it means something: a head shot, a kill, nothing left to shoot
	},
	Font = "rbxasset://fonts/families/Montserrat.json",
	Edge = { Color = Color3.new(0, 0, 0), Width = 1, Mark = 0.6, Text = 0.35 }, --@ Dark edge round dots and strokes, and round text, so they read over snow and sky
	Hidden = 0.01, --@ Opacity under which a shape isn't drawn at all
	Cut = 0.985, --@ Share of an arc's sweep that is solid before its end
}

return Config
