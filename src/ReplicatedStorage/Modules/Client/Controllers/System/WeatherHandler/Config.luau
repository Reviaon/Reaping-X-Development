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
		Slots = 24, --@ Drops, and splashes, one frame can start; every Emit in a frame comes out where its emitter ends up, so each needs its own
		Lift = 0.05, --@ Studs a splash sits off the surface it hit
		Solid = true, --@ Drops pass through parts with collision off (leaves, grass) and land on what you'd stand on
		Splash = 1, --@ Multiplier on the kit's splash counts
	},

	Bodies = { --@ Body effects drawn from the `Weathered` status
		Range = 160, --@ Studs from the camera within which they show at full detail
		Least = 0.5, --@ Share of that range kept at the lowest detail
		Poll = 0.5, --@ Seconds between range checks
		Fade = 1.5, --@ Seconds the emitters stay after switching off, so their particles finish
	},
} :: Types.Config
