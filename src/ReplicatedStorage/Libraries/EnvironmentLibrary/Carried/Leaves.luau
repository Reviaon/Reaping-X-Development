local Types = require("../Types")

return {
	Images = { "rbxassetid://73258641449589", "rbxassetid://84266688118744" }, --@ Painted near white and tinted, so one leaf serves every plant
	From = { "WindTree", "WindCanopy", "WindFoliage" }, --@ Torn from parts carrying these sway tags; with none near, none fly
	Lift = 0, --@ Studs over that part it starts; a lifted one is also thrown up at `Loft`
	Open = false, --@ Whether the part must be under open sky
	Colors = { Color3.fromRGB(98, 142, 62), Color3.fromRGB(134, 158, 66), Color3.fromRGB(196, 150, 62) }, --@ Used when the plant's part is grey, its colour being in its texture
	Size = NumberRange.new(0.45, 0.85), --@ Studs across
	Rate = 12, --@ Tried a second at `Wind.Config.Full` wind; dropped unless a gust is passing
	Most = 26, --@ Alive at once
	Calm = 0.12, --@ Chance kept in a lull
	Fall = 2.6, --@ Studs a second it sinks in still air
	Loft = 7, --@ Studs a second it is thrown up when a gust lifts it off the ground
	Spin = 4.5, --@ Radians a second it tumbles at
	Relift = 0.7, --@ Strength of gust that picks a lying one up again
	Life = NumberRange.new(9, 15), --@ Seconds it lasts at most
	Stay = 4, --@ Seconds it lies before fading
} :: Types.Carried
