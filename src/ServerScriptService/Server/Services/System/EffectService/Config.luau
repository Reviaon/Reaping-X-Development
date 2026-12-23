local Types = require("./Types")

local Config: Types.Config = {
	Rate = { PerSecond = 20, Burst = 40 }, --@ Visuals one client may relay a second, and how many at once
	Distance = 100, --@ Studs from the sender's root a `Position` may be
	Warnings = 20, --@ Most refused paths Studio names in one session
	Text = 64, --@ Longest string accepted, paths and methods included

	Library = { "Modules", "Effects" }, --@ Under ReplicatedStorage; the folder effect paths are read from

	--@ Every visual a client may relay. `Anchor` is where it plays and must be sent; any field not listed is dropped.
	--@ A field is "Text", "Flag", a NumberRange the number is held to, or { Longest = studs } for a Vector3.
	Effects = {
		["Movement.DodgeVisuals"] = {
			Anchor = "Character",
			Method = "Dodge",
			Fields = { Direction = "Text", Duration = NumberRange.new(0, 3), Redirect = "Flag" },
		},
		["Movement.SlideDust"] = { Anchor = "Character", Fields = { On = "Flag" } },
		["Movement.SwimBody"] = { Anchor = "Character", Fields = { On = "Flag" } },
		["Movement.WaterSplash"] = {
			Anchor = "Position",
			Fields = { Scale = NumberRange.new(0, 4), Ripple = "Text", Volume = NumberRange.new(0, 1) },
		},
		["Movement.DiveSplash"] = {
			Anchor = "Position",
			Fields = { Scale = NumberRange.new(0, 4), Carry = { Longest = 60 } },
		},
	},

	--@ The same rule for every module in a folder, so a new weapon or mob needs nothing here
	Folders = {
		["Combat.Weapons"] = {
			Anchor = "Character",
			Method = "Attack",
			Fields = { ComboIndex = NumberRange.new(1, 50), Speed = NumberRange.new(0.1, 10), WeaponId = "Text" },
		},
		["Combat.Mobs"] = {
			Anchor = "Character",
			AnyMethod = true, --@ A morph's moves name their own timelines
			Morph = true, --@ Only while the sender is morphed
			Fields = { ComboIndex = NumberRange.new(1, 50), Speed = NumberRange.new(0.1, 10), Shot = "Text" },
		},
	},
}

return Config
