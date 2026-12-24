local Types = require("../Types")

return {
	Images = { "rbxassetid://103511837803780", "rbxassetid://81596833422689", "rbxassetid://130617837579813", "rbxassetid://88574071461167" }, --@ A newspaper sheet, a flyer, a crumpled page and a torn bit
	From = { "WindLitter" }, --@ Blown off parts carrying this tag (loose paper and trash), in any arena
	Lift = 0.5, --@ Studs over that part it starts, thrown up at `Loft`
	Open = true, --@ Only from under open sky, so paper indoors stays put
	Colors = { Color3.fromRGB(226, 214, 186), Color3.fromRGB(208, 200, 184) },
	Size = NumberRange.new(0.8, 1.5), --@ Studs across
	Rate = 5, --@ Tried a second at `Wind.Config.Full` wind; dropped unless a gust is passing
	Most = 18, --@ Alive at once
	Aloft = NumberRange.new(0.3, 9), --@ Studs over the street one starts at in an arena whose `Adrift` names it, where it blows in from anywhere outdoors
	Calm = 0, --@ Chance kept in a lull
	Fall = 3.2, --@ Studs a second it sinks in still air
	Loft = 9, --@ Studs a second it is thrown up when a gust lifts it
	Spin = 3.6, --@ Radians a second it tumbles at
	Relift = 0.6, --@ Strength of gust that picks a lying one up again
	Life = NumberRange.new(9, 14), --@ Seconds it lasts at most
	Stay = 5, --@ Seconds it lies before fading
} :: Types.Carried
