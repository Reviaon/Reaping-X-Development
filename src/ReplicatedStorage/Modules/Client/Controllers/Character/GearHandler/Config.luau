--[[@
	**Gear config**: how worn gear shuffles as its wearer moves
	- **Profiles:** gear names one in its `Sway`; a new kind of gear is a new entry here
	- Kicks are speeds, in the limb's own axes (X right, Y up, Z back). A spring kicked at `v` swings about `0.64 * v / Speed` far at a `Damper` of 0.35
]]
local Types = require("./Types")

return {
	Slow = 10, --@ Studs/s at and under which a step kicks at `SlowStrength`
	Fast = 22, --@ Studs/s at and over which a step kicks at full strength
	SlowStrength = 0.55,
	Variance = 0.25, --@ Most a step's strength varies either way, as a share of it, so no two look the same
	LeftLeg = "Left Leg", --@ Gear rocks one way on this leg's steps and the other way on the other's
	MinChange = 0.05, --@ Studs/s of velocity change in a frame under which gear doesn't lag, so standing still stays still
	MaxChange = 40, --@ Most studs/s of the wearer's velocity change one frame can pass on (knockback, landings)
	StillMove = 0.001, --@ Studs (and studs/s) under which gear has settled
	StillTurn = 0.0005, --@ Radians (and radians/s) under which gear has settled

	--@ Speed: how quickly it swings back. Damper: how soon it settles (1 = no swing). Bounce: studs/s down per step.
	--@ Rock: radians/s per step; Y and Z change sides with the foot. Scatter: most extra radians/s either way per step.
	--@ Inertia: studs/s it lags per stud/s the wearer's velocity changes. MaxMove (studs) and MaxTurn (radians) cap it.
	Profiles = {
		Quiver = {
			Speed = 18,
			Damper = 0.35,
			Bounce = 1.8,
			Rock = Vector3.new(0.5, 0, 1),
			Scatter = 0.15,
			Inertia = 0.02,
			MaxMove = 0.12,
			MaxTurn = math.rad(6),
		},
		Arrow = { --@ On top of the bag's own sway, so the arrows rattle in it
			Speed = 26,
			Damper = 0.3,
			Bounce = 0.9,
			Rock = Vector3.zero,
			Scatter = 1.4,
			Inertia = 0,
			MaxMove = 0.07,
			MaxTurn = math.rad(5),
		},
		Back = {
			Speed = 16,
			Damper = 0.35,
			Bounce = 1.6,
			Rock = Vector3.new(0.25, 0, 0.65),
			Scatter = 0.1,
			Inertia = 0.02,
			MaxMove = 0.12,
			MaxTurn = math.rad(4),
		},
		Leg = {
			Speed = 20,
			Damper = 0.35,
			Bounce = 1,
			Rock = Vector3.new(1.5, 0.35, 0),
			Scatter = 0.25,
			Inertia = 0.01,
			MaxMove = 0.08,
			MaxTurn = math.rad(8),
		},
	},
} :: Types.Config
