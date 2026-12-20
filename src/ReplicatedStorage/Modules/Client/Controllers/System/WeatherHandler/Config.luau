local Types = require("./Types")

return {
	Kits = { "Storage", "Particles", "WeatherVFX" }, --@ Under ReplicatedStorage; one model per weather kit, plus `Bodies`
	Folder = { "World", "Visuals" }, --@ Under Workspace; where effect hosts are parented
	Shelter = { "World", "Map" }, --@ Under Workspace; what drops can land on (with Terrain)
	Live = { "World", "Live" }, --@ Under Workspace; characters that can show a body effect
	WaterTag = "Water", --@ CollectionService tag on water surfaces; drops land on them though they don't collide
	Ramp = 4, --@ Seconds an effect takes to come in or die away; matches the lighting crossfade
	Linger = 2, --@ Seconds a stopped effect's host stays so its last particles finish

	Rain = { --@ Defaults for the `Rain` effect; a weather's `Effects.Rain` overrides any of them
		Kit = "AcidRain", --@ Kit model under `Kits`: `Drops` and `Splash` folders of emitters, `Fall` attribute
		Rate = 400, --@ Drops a second at full strength and full detail
		Least = 0.35, --@ Share of the rate kept at the lowest detail
		Radius = 45, --@ Studs round the view that drops land within; centred between the camera and the character
		Reach = 30, --@ Most studs the circle grows by to take in a camera pulled back from the character (the rate grows with it)
		Near = 18, --@ Studs inside which drops fall all round, even behind the camera
		Lead = 0.5, --@ Seconds of the player's run the rain is centred ahead by, so a runner meets falling drops
		Ceiling = 150, --@ Studs above the view each drop's column is searched from, back up its fall line so it lands where it was aimed; cover above this is missed
		Depth = 200, --@ Studs below the player a column is searched to
		Slots = 24, --@ Drops one frame can start, shared among the kit's emitters by rate (each gets its share plus one); every Emit in a frame comes out where its emitter ends up, so each drop needs its own
		Lift = 0.05, --@ Studs a splash sits off the surface it hit
		Solid = true, --@ Drops pass through parts with collision off (leaves, grass) and land on what you'd stand on
		Splash = 1, --@ Multiplier on the kit's splash counts
		Ripple = "Drip", --@ Ripples kind laid where a drop lands on a `Water` surface; "" for none
		RippleChance = 0.04, --@ Share of drops on the water that draw one; 0.06 gave 46 a second treading in full rain, about 30 up at once
		RippleScale = NumberRange.new(0.45, 0.8), --@ Picked per drop, against the sheet's own footprint
	},

	Surf = { --@ Defaults for the `Surf` effect: wind-driven chop over open water and spray thrown up where it meets rocks, banks and posts; a weather's `Effects.Surf` overrides any of them (a nested table overrides key by key)
		Cell = 3, --@ Studs per grid cell the water round the player is sorted into: open water, or something breaking the surface
		Band = 0.5, --@ Studs above and below the surface a part must reach into to count as breaking it
		Range = 70, --@ Studs round the player the water is sorted within
		Budget = 120, --@ Cells sorted a frame, so a fresh stretch of water fills in over a few frames
		Least = 0.4, --@ Share of the rates kept at the lowest detail
		Neighbours = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }, --@ The cells beside one: an open cell touching a breaking one across these is a waterline
		Smooth = 2, --@ Cells round a waterline whose breaking cells set which way it faces (nearer ones count more), so a diagonal shore faces smoothly instead of stepping between the grid's directions
		Chop = { --@ Crests rolling over open water with the wind
			Kind = "Wade", --@ Ripples kind; directional, so its crest leads the way the wind blows
			Rate = 14, --@ Crests a second at full storm and full wind power
			Burst = 6, --@ Most laid in one frame after a hitch
			Radius = 55, --@ Studs round the player they're laid within
			Spread = 25, --@ Degrees either side of the wind a crest may face
			Scale = NumberRange.new(1.4, 2.6), --@ Picked per crest, against the kind's own size
			Duration = NumberRange.new(1.2, 1.9), --@ Seconds each plays
			Transparency = 0.35,
			Drift = 0.3, --@ Share of the wind's speed each crest is carried downwind at
		},
		Spray = { --@ Jae's `ShoreSplash` thrown up along stretches of waterline facing into the wind
			Asset = { "Storage", "Particles", "EnvironmentVFX", "ShoreSplash" }, --@ Under ReplicatedStorage: an invisible box (authored 49.6 long, 4.7 tall, 9.2 across) whose emitters fill it and fire upward, so it is stretched along each stretch of shore
			Rate = 0.03, --@ Splashes a second per stud of waterline facing straight into the wind, at full storm and full wind power
			Facing = 1.5, --@ Power on how squarely a waterline faces the wind; higher keeps the spray to the faces it's driven straight at
			Range = 60, --@ Studs round the player waterlines splash within
			Refresh = 0.25, --@ Seconds between re-reading the stretches near the player and how they face the wind
			Burst = 3, --@ Most thrown in one frame after a hitch
			Turn = 35, --@ Degrees apart two touching waterline cells may face and still be one stretch
			MinLength = 6, --@ Shortest stretch the box is laid along; a lone rock gets this
			MaxLength = 30, --@ Longest; a longer shore is split into several stretches
			Offset = 1, --@ Studs out into the water from the waterline the box is centred
			Depth = 0.6, --@ Share of the box's authored depth across the shore kept
			Amount = 1, --@ Multiplier on each emitter's `EmitCount`, after scaling it by the stretch's share of the authored length
			Pool = 10, --@ Boxes kept (their sound is taken out: the splash is silent); one is busy until its longest-lived particle has gone, since its particles are locked to it
			Ripple = "Exit", --@ Ripples kind laid along the stretch as it hits; "" for none
			RippleEvery = 8, --@ Studs of stretch per ripple
			RippleScale = NumberRange.new(0.6, 1),
		},
		Slosh = { --@ The lakes rock like water in a bowl carried side to side: each `Water` part tilts back and forth about the middle of its surface, across the wind, on every client in step (server time)
			Angle = 0.15, --@ Degrees of tilt at the end of each swing, at full storm and full wind power; a 430-stud lake's rim rises and falls about 1.1 studs
			Period = 7, --@ Seconds for one swing there and back
			Follow = 0.5, --@ Share a second the tilt's axis turns toward the wind's, so gusts don't jerk it
			Step = 0.002, --@ Degrees the tilt must change before a lake is moved again
		},
	},

	Lightning = { --@ Defaults for the `Lightning` effect, which draws the server's strikes; a weather's `Effects.Lightning` overrides any of them
		Kit = "Lightning", --@ Folder under `Kits` holding the parts below; each is played through ForgeVFX (which also plays its sounds), with a flash of its own lights
		Ground = "LightningStrikeGround", --@ Part stood on the struck surface
		Water = "LightningStrikeWater", --@ Part used instead when the strike lands on a `Water`-tagged surface
		Charge = "Charge", --@ Part at the bolt's top, in the cloud
		Copies = 3, --@ Copies of each part taken in turn, so close strikes don't share one
		LightTime = 0.2, --@ Seconds a part's own lights stay lit
		Strikes = 3, --@ Strikes' worth of bolt parts made when the storm starts
		Height = 220, --@ Studs above the strike the bolt comes down from
		Segments = 40, --@ Parts the main stroke is drawn with at full detail
		Least = 0.4, --@ Share of the segments kept at the lowest detail
		Branches = 3, --@ Forks off the main stroke
		BranchLength = 0.45, --@ Share of the drop left below a fork that it reaches down
		BranchSpread = 55, --@ Most degrees a fork veers from straight down
		BranchThickness = 0.55, --@ A fork's thickness against the stroke's
		Lean = 0.35, --@ Share of the height the top sits off straight above the strike
		Bow = 0.18, --@ Share of the height the path bends between its ends
		Wander = 0.055, --@ Share of the height it kinks sideways
		Jaggedness = 2.6, --@ Kinks along its length; 1 is almost smooth
		Writhe = 0, --@ How fast the kinks move while it stands; 0 is a still photograph of a bolt
		Thickness = 1.5, --@ Studs across the stroke at its widest
		Color = Color3.fromRGB(170, 215, 255), --@ The bolt's colour
		Strike = 0.15, --@ Seconds the bolt takes to come down
		Hold = 0.1, --@ Seconds it stays struck and pulsing before it goes
		Pulses = 2, --@ Times it dims and brightens across the hold
		PulseDepth = 0.3, --@ How far it dims at the bottom of a pulse (0 none, 1 gone)
		Flicker = 22, --@ Rough flickers a second
		FlickerDepth = 0.4, --@ How far a flicker dips, on top of the pulse
		Dissipate = 0.2, --@ Seconds the fade out takes
		Spread = 0.6, --@ How far it writhes apart as it fades
		Flash = { { 0, 0.56, 0.26 }, { 0.08, 0.14, 0.21 }, { 0.15, 0.22, 0.16 }, { 0.59, 0.02, 0.04 }, { 1, 0, 0 } }, --@ Screen flash keys: share of `FlashTime`, Brightness, Contrast (the rig's ColorCorrection curve)
		FlashTime = 1, --@ Seconds the screen flash lasts
		FlashRange = 600, --@ Studs from the camera at which a strike no longer flashes the screen
		Shake = "Lightning", --@ ShakeLibrary shape felt near a strike
		ShakeRange = 140, --@ Studs from the character inside which a strike shakes the camera, fading to nothing at the edge
	},

	Swell = { --@ Defaults for the `Swell` effect, which raises stylized water (`Utilities/StylizedWater`) into storm waves as the weather comes in and lets it settle as it goes; each water preset's `Storm*` keys say how far
		Strength = 1, --@ Share of full storm the waves reach in this weather, 0 to 1
	},

	Bodies = { --@ Body effects drawn from the `Weathered` status
		Range = 160, --@ Studs from the camera within which they show at full detail
		Least = 0.5, --@ Share of that range kept at the lowest detail
		Poll = 0.5, --@ Seconds between range checks
		Fade = 1.5, --@ Seconds the emitters stay after switching off, so their particles finish
	},
} :: Types.Config
