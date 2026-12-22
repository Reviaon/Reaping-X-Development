local Types = require("./Types")

return {
	Scale = 1.5, --@ Size it is flown at (the model was made at 1); at 1.5 the claw closes round a whole body

	Rotors = { --@ It hangs from two rotors, one in each wing (Jae), so it leans about the line between them, belly swinging under, and each wing is held up on its own
		Out = 15.7, --@ Studs at scale 1 each rotor is out from the middle
		Up = 8.8, --@ And above the hatch's mouth
		Ride = 1.1, --@ Studs each rotor rides up and down on its own, all the time: together they lift it, apart they rock its wings
		Rate = 0.22, --@ How quickly they ride (noise per second); a craft this wide rocks slowly
		Flying = 0.6, --@ Share of that while it flies in and out
	},

	Tilt = { --@ It goes where its two rotors point: nose down the whole time it flies forward, nose up to brake, one wing dropped to slide or turn that way
		Cruise = math.rad(9), --@ Most nose down just from flying forward, held as long as it does
		Speed = 100, --@ Studs a second at which it leans that far
		Pitch = 0.013, --@ Radians more per stud/s/s along its nose, so it dips harder pulling away and flares to stop
		Roll = 0.026, --@ Radians per stud/s/s across it
		Climb = math.rad(16), --@ Nose down more diving, up climbing, when it falls or rises at `Speed` while flying that fast
		Max = math.rad(37), --@ It leans toward this without ever reaching it, so a hard turn or flare never stops dead at a limit
		Lead = 0.4, --@ Seconds it leans before it moves: the lean is what moves it
		Smooth = 0.75, --@ Seconds either side its path is read at for its lean; it is wide and heavy, so small bumps don't tip it
		Sample = 0.2, --@ The same for the pull the claw's cables feel
		Still = 2, --@ Studs a second along the ground under which it holds its hover heading
		Turn = 14, --@ Studs a second along the ground from which its nose follows where it is going; in between it swings round
	},

	Approach = { --@ The way in (Jae: 100x better): out of the border already fast, down onto the treetops, flat out across them, then it stands on its tail and swings round into the hover. Where it goes is the server's (`RetrievalService` `RunIn`); this is how it flies it
		Speed = 140, --@ Studs a second flat out; a short run in never gets that fast
		Emerge = 0.62, --@ Share of that it is already doing as it comes out of the border
		Gather = 2.2, --@ Seconds it takes to pick up the rest
		Brake = 4.8, --@ Seconds from flat out to a standstill; shorter flares harder
		Longest = 18, --@ Most seconds the whole way in takes; from far across a big arena it flies faster to keep to it
		Nose = 0.75, --@ Seconds ahead along its path its nose points, so its tail slides out round the last turn
		Carry = 5, --@ Studs it swings on past the body as it stops, before it leans back over it
		Drop = 2.2, --@ Studs it sinks below its hover catching its own weight, at the same moment
		Late = 1.1, --@ Seconds before it stops that swing begins
	},

	Path = { --@ The way out is never a straight line: it lifts off before curving away (side seeded per flight)
		Out = NumberRange.new(0.14, 0.28), --@ Share of the way out's length it swings to one side
		Lift = 0.3, --@ Share of the climb out it rises almost straight up before pulling away
		Vanish = 0.6, --@ Share of its average speed it is doing as it goes back through the border, after lifting off from a standstill
	},

	Wobble = { --@ Hovering is never perfect: it drifts and corrects, steadying itself while the claw is down
		Flight = 1.4, --@ Studs it wanders while flying in and out
		Bumps = 0.18, --@ Studs of quick, small turbulence on top, all the time
		BumpRate = 0.9, --@ How quickly the bumps come (noise per second)
		Arrive = 3, --@ Studs it wanders as it comes to a stop over the body
		Steady = 1.2, --@ While it lowers, loads and raises the claw (the gust corrections in `Hold` keep it moving on top)
		Loaded = 1.6, --@ Once the body is aboard and it gets ready to leave
		Rate = 0.3, --@ How quickly the drift wanders (noise per second)
		Vertical = 0.45, --@ Share of the drift that is up and down
		Yaw = math.rad(2), --@ How far it swings its nose either way; two rotors turning against each other hold it straight
		Blend = 2, --@ Seconds the drift fades in before arriving and out after leaving
	},

	Hold = { --@ Holding a hover is constant work (Jae: never perfectly still), and it has two rotors to do it with: a gust pushes it off its spot and catches one wing more than the other; each rotor levels its own wing first, quickly, then the two together lean it back over its spot (`Tilt`), overshooting a little
		Every = NumberRange.new(1.6, 3.2), --@ Seconds between gusts (seeded per flight, so every client sees the same)
		Push = NumberRange.new(0.8, 1.5), --@ Studs a gust pushes it off before it is caught (with a few overlapping, about 2 at most)
		Vertical = 0.35, --@ Share of a push that can be up or down
		Catch = 1.4, --@ How quickly a push builds and is caught (furthest off about 1.6 s after the gust); higher is snappier and leans harder
		Overshoot = 0.5, --@ How far it swings past its spot coming back (radians a second of the swing); 0 for none
		Life = 9, --@ Seconds after which a gust is no longer felt
		Blend = 2, --@ Seconds it fades in arriving and out leaving
		Wing = { --@ What the gust does to the wing it catches
			Lift = NumberRange.new(0.6, 1.5), --@ Studs that rotor is thrown up or down
			Twist = NumberRange.new(0.3, 0.9), --@ Studs it is thrown forward or back, which swings the nose until the two rotors pull it straight
			Other = 0.35, --@ Share of that the other rotor goes the opposite way
			Catch = 2.4, --@ As above, for a wing: furthest off about 0.8 s after the gust
			Overshoot = 1.1,
		},
	},

	Hull = { --@ Boxes a shot at it can hit: studs at scale 1 from the hatch's mouth, its right along X, up along Y, its nose along -Z
		{ At = Vector3.new(0, 5.95, -1), Size = Vector3.new(12, 10.3, 31.3) }, --@ Body
		{ At = Vector3.new(0, 5.8, -19.3), Size = Vector3.new(6.7, 6, 5.3) }, --@ Nose
		{ At = Vector3.new(0, 7.6, 0.7), Size = Vector3.new(58.7, 3.7, 18.7) }, --@ Wings
		{ At = Vector3.new(0, -1.2, -14.3), Size = Vector3.new(3.4, 2.7, 4.7) }, --@ Turret
	},
	Span = 40, --@ Studs at scale 1 from the hatch's mouth no part of it is past, so a shot further off skips the boxes

	Turret = Vector3.new(0, -1.67, -13.5), --@ Where its guns turn about: studs at scale 1 from the hatch's mouth, like `Hull`

	Round = { --@ What its guns fire: a real round that takes time to arrive, so moving across it helps
		Speed = 450, --@ Studs a second
		Reach = 400, --@ Studs it flies before it is gone
	},

	Wash = { --@ The rotor wash on the ground under it: clients push foliage with it, the server blows fires out with it (`Carrier.Gust`)
		Radius = 46, --@ Studs along the ground it reaches
		Height = 45, --@ Studs above or below the ground under it that it reaches (canopy included)
		Full = 38, --@ Studs of height above the ground under it at or under which it blows at full strength
		None = 110, --@ Studs of height from which it no longer reaches the ground
	},
} :: Types.Config
