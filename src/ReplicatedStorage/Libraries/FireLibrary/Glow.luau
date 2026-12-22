--[[@
	**Glow**: the light somebody burning throws, one for the whole body however much of it burns
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = true,
	Layers = {},
	Light = { Color = Paint.Glow, Range = 13, Brightness = 0.75, Flicker = 0.4 },
	Sink = 1,
} :: Types.Entry
