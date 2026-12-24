local Types = require("../Types")

return {
	Images = { "rbxassetid://103214864588215", "rbxassetid://132019443913508" }, --@ Painted near white and tinted with the ground's colour
	Ground = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }, --@ Kicked up off ground of these materials, wherever it is in view
	Tufts = 0.8, --@ And off any tuft of tall grass there, from this share of its height, so they come off the tips and not out of sight between the stems
	Burst = NumberRange.new(5, 9), --@ How many come up together
	Lift = 0.6, --@ Studs over the ground they start, thrown up at `Loft`
	Open = true, --@ Only from under open sky
	Colors = { Color3.fromRGB(96, 146, 48), Color3.fromRGB(122, 158, 56) }, --@ Used when the ground's part is grey, its colour being in its texture
	Sunlit = { Color = Color3.fromRGB(190, 232, 122), Share = 0.45 }, --@ Mixed into that colour, since a blade as green as the grass behind it can't be seen
	Size = NumberRange.new(1.2, 2), --@ Studs across
	Rate = 3.5, --@ Bursts tried a second at `Wind.Config.Full` wind; dropped unless a gust is passing
	Most = 34, --@ Alive at once
	Calm = 0, --@ Chance kept in a lull
	Fall = 3, --@ Studs a second it sinks in still air
	Loft = 13, --@ Studs a second it is thrown up when a gust lifts it off the ground
	Spin = 6, --@ Radians a second it tumbles at
	Relift = 0.65, --@ Strength of gust that picks a lying one up again
	Life = NumberRange.new(5, 9), --@ Seconds it lasts at most
	Stay = 2, --@ Seconds it lies before fading
} :: Types.Carried
