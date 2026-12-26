local Paint = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary/Paint")

local Types = require("./Types")

return {
	Tag = "Water", --@ CollectionService tag on water surfaces; every Texture under one scrolls
	ScrollTag = "WaterScroll", --@ Tag on a part that isn't water but whose Textures scroll the same way (a layered lake's top sheet, `Forest Arena.Main.WaterSurface`)
	Folder = { "World", "Visuals" }, --@ Under Workspace; where foam is hosted
	Layers = { --@ Studs a second each texture layer scrolls, as { U, V }, by its image; the layers go different ways so they slide across one another
		["rbxassetid://10023784358"] = { 1, 0.4 },
		["rbxassetid://10024759135"] = { -1.6, 1 },
	},
	Default = { 1, 0 }, --@ Scroll for a texture whose image isn't in `Layers`; { 0, 0 } stands still
	Wobble = 0.1, --@ Share of its speed a layer's scroll wanders by, on noise so it eases rather than jitters
	WobbleSpeed = 0.08, --@ How quickly that wander moves

	Stylized = { --@ Animated stylized surfaces (`Utilities/StylizedWater`) on parts tagged `Tag`; each part's `Preset` attribute picks the look (`LargeLake` for the Forest's big lake)
		Enabled = true,
		Tag = "StylizedWater", --@ Separate from `Water`: the swim volumes stay as they are, and a stylized part marks only the drawn surface
	},

	Wade = { --@ Walking through water shallower than the hips: a crest on the water at every planted foot, and the wade sound worn while moving
		Effect = { "Storage", "Particles", "MovementVFX", "Swimming", "Wade" }, --@ Under ReplicatedStorage; sounds faded in and out, emitters authored on switched only with `Spray`
		Timeout = 30, --@ Seconds to wait for it
		Reach = 3.5, --@ Studs below the root the surface may sit and still be waded
		Interval = 0.1, --@ Seconds between looks
		FadeIn = 0.2,
		FadeOut = 0.4,
		Pitch = NumberRange.new(0.92, 1.08), --@ Times its sounds' speed, drawn again each time they start
		Spray = false, --@ The kit's 3D spray at the waterline; off now that each step draws a crest
		Crest = "Wade", --@ Ripples kind laid at each foot planted under the water, facing the wader's travel; every player nearby, from FootstepHandler's plants
		CrestSpeed = 0.75, --@ Least studs a second of travel that draws one
		Steps = "FootstepHandler", --@ Handler whose `Planted` signal gives the plants
	},

	Limbs = { --@ Spray where each body part of a swimmer crosses the waterline while it moves, and a splash where a part plunges in (each arm stroke); every player nearby, so swimmers see one another's
		Wake = { "Storage", "Particles", "MovementVFX", "Swimming", "Wake" }, --@ Under ReplicatedStorage; its emitters authored on are copied per part, scaled
		Splash = { "Storage", "Particles", "MovementVFX", "Swimming", "Splash" }, --@ The ripple emitter and the sound are taken from it
		Ripple = "Drip", --@ Ripples kind laid on the water at each plunge
		Parts = { --@ Body part -> its spray: `Scale` sizes it, `Rate` is the share of the Wake's rate at `FullSpeed`, `Splash` lets its far end (the hand, along the part's -Y) splash as it plunges in. Legs and head stay under or over the water while swimming; add them here to give them spray
			Torso = { Scale = 0.8, Rate = 0.7, Splash = false },
			["Left Arm"] = { Scale = 0.5, Rate = 0.6, Splash = true },
			["Right Arm"] = { Scale = 0.5, Rate = 0.6, Splash = true },
		},
		Reach = 110, --@ Studs from the camera within which swimmers get spray
		Least = 0.5, --@ Share of `Reach`, rates and bursts kept at the lowest detail
		Scan = 0.2, --@ Seconds between looks for who is in the water
		MaxSwimmers = 8,
		Slack = 2, --@ Studs above the surface the root may be and still be asked about (the crawl rides above it)
		MinDepth = -0.8, --@ Root depth range that counts as swimming; deeper is diving, shallower is wading (WaterHandler/Wade)
		MaxDepth = 3.5,
		Lift = 0.05, --@ Studs above the water the spray and splash sit
		MinSpeed = 1.5, --@ Studs a second a part's crossing must move across the water to spray
		FullSpeed = 10, --@ Crossing speed for the full rate
		SplashSpeed = 1.5, --@ Studs a second downward a hand must plunge through the surface to splash (the crawl enters at about 2.4–3.8)
		SplashFull = 6, --@ Plunge speed for a full splash; slower is smaller
		SplashGap = 0.3, --@ Seconds before the same part can splash again
		SplashScale = 0.6, --@ Size of the splash's spray against the Wake's
		SplashBurst = 0.6, --@ Share of each Wake emitter's `EmitCount` burst a full splash throws
		RippleScale = 1, --@ Size of the ripple against its sheet's own footprint (2.1 studs), times the splash's strength
		RippleLeast = 0.7, --@ Least share of that a weak plunge still draws; the crawl's slow hands gave 0.35, under a stud
		SplashVolume = 0.08, --@ Volume of a full splash's sound
		SplashPitch = NumberRange.new(0.95, 1.3), --@ Its pitch, picked per splash
		SoundGap = 0.15, --@ Seconds between splash sounds from one swimmer
		Linger = 1.5, --@ Seconds spray lingers after a swimmer leaves before it is taken away
	},

	Silt = { --@ Sand a swimmer's kicks lift off the bed as they pass close over it; every player nearby
		Reach = 90, --@ Studs from the camera within which it is drawn
		Least = 0.5, --@ Share of that, and of the puffs, kept at the lowest detail
		Scan = 0.1, --@ Seconds between looks at each body
		Under = 3.5, --@ Studs of water over the root that count as under it
		Near = NumberRange.new(4, 9), --@ Studs from the root down to the bed: up to the first it lifts most, past the second nothing (a dive stops 3.5 off it)
		Speed = NumberRange.new(2.5, 14), --@ Studs/s the body must move to lift any, and to lift the most
		Slow = 0.4, --@ Share of a sprinting swimmer's that the slowest stroke lifts
		Weakest = 0.12, --@ Share of a full patch under which none is laid
		Jumped = 80, --@ Studs/s past which the body was put there, not swimming
		Every = 2, --@ Studs swum from one patch to the next
		Loose = { [Enum.Material.Sand] = true, [Enum.Material.Ground] = true, [Enum.Material.Mud] = true }, --@ Beds that give it, by material
		Patch = Vector3.new(3, 3, 0.2), --@ Studs of bed one lifts off, wide enough that no single source shows
		Over = 0.3, --@ Studs off the bed it starts
		Behind = 1.5, --@ Studs behind the root, under the legs that kick
		Stray = 0.9, --@ Most studs to either side of that
		Lean = 25, --@ Degrees off the bed's upright it is thrown, back against the way they swim
		Pale = 0.55, --@ Share of white in the bed's own colour, or it can't be seen against it
		Puffs = { --@ A slow, low breath that spreads, hangs in the water and settles
			{ Texture = Paint.Haze, Tint = true, Count = 7, Color = Paint.Shade(Color3.new(1, 1, 1)), Size = Paint.Fade(0.8, 2.4, 3.4, 4.2), Transparency = Paint.Fade(1, 0.25, 0.48, 0.76, 1), Life = NumberRange.new(1.8, 3.2), Speed = NumberRange.new(1.2, 3.8), Drag = 1.6, Spread = 50, Fall = 0.2, Glow = 0, Bright = 1.7 },
		},
	},

	Underwater = { --@ While the camera is under: the `Underwater` environment overlay (lighting, bed, muffle) and the field
		Key = "Underwater", --@ Overlay key on EnvironmentHandler
		Overlay = "Underwater", --@ EnvironmentLibrary/Overlays entry
		Depth = 0.05, --@ Studs the camera must be under before it counts
		Field = { --@ Motes and rising bubbles in a box ahead of the camera, kept inside the pool, and a blur thicker looking down
			Box = Vector3.new(56, 34, 60), --@ Studs; shrunk to fit a smaller pool
			Forward = 18, --@ Studs ahead of the camera the box sits
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Motes = {
				Rate = 46,
				Prewarm = 210, --@ Burst that fills the box on entry
				Lifetime = NumberRange.new(7, 13),
				Size = { { 0, 0.2 }, { 1, 0.26 } },
				Color = Color3.fromRGB(198, 232, 246),
				Transparency = { { 0, 1 }, { 0.2, 0.62 }, { 0.8, 0.66 }, { 1, 1 } },
				Speed = NumberRange.new(0.15, 0.8),
				Acceleration = Vector3.new(0.4, 0.55, 0.15),
				Drag = 1.4,
			},
			Risers = {
				Rate = 7,
				Prewarm = 16,
				Lifetime = NumberRange.new(2.5, 5.5),
				Size = { { 0, 0.22 }, { 1, 0.34 } },
				Color = Color3.fromRGB(224, 248, 255),
				Transparency = { { 0, 1 }, { 0.15, 0.4 }, { 0.85, 0.5 }, { 1, 1 } },
				LightEmission = 0.75,
				Speed = NumberRange.new(0.5, 1.5),
				Spread = 55,
				Acceleration = Vector3.new(0.2, 6.5, 0),
				Drag = 2.2,
			},
			DetailShare = 0.5, --@ Share of rates and prewarm kept at the lowest detail
			BlurName = "UnderwaterBlur",
			BlurDown = 11, --@ Blur looking straight down
			BlurUp = 6, --@ Blur looking straight up
			FadeDepth = 1.5, --@ Studs under over which the field eases to full
			IntensityRate = 10,
			PitchRate = 8,
		},
	},

	Foam = { --@ A line of foam laid round whatever stands in the water (banks, rocks, trunks), swelling along its length
		Enabled = false, --@ Off (Jae): the lakes' layered surface (`Forest Arena.Main.WaterSurface`) makes the foam now, from pale glass over a glowing layer; true lays these animated lines again
		Reach = 110, --@ Studs from the player within which foam is laid
		Slack = 15, --@ Studs past `Reach` before a line is taken away, so one at the edge doesn't flicker
		Least = 0.4, --@ Share of `Reach` and `MaxBeams` kept at the lowest detail
		Scan = 0.5, --@ Seconds between looks for objects that have come into reach
		Builds = 10, --@ Objects laid per look at most, nearest first
		Rays = 400, --@ Rays one look may cast tracing outlines, so laying never spikes a frame
		Retry = 8, --@ Seconds before an object that got no foam is tried again (its mesh may not have streamed in)
		MaxObjects = 150, --@ Objects with foam out at once at most
		MaxBeams = 600, --@ Pieces of foam out at once at most; the real budget, since every piece costs drawing
		MaxFound = 500, --@ Parts one look may be handed
		Relay = 0.35, --@ Share of the reach the player moves before a bank only partly laid is laid again
		MinSurface = 20, --@ Studs across a water part's top must be, both ways, to carry foam
		Level = 0.98, --@ How near upright a water part's top must face; 1 is dead level
		MinSpan = 0.75, --@ Studs across the smallest object that gets foam
		MaxSpan = 4000, --@ Studs across the largest; lower it to leave the banks bare
		Hidden = 0.9, --@ Transparency at or past which a part is taken as unseen and skipped
		Solid = true, --@ Skips parts with collision off (grass, leaves)
		Depth = 1.2, --@ Studs thick the look at the surface is
		Probe = 0.05, --@ Studs above the water an outline is read at
		SegmentLength = 2.5, --@ Studs of outline per piece round a shape that isn't a block
		MinSegments = 6, --@ Fewest pieces round such a shape
		MaxSegments = 96, --@ Most pieces round such a shape; past this a big bank's points spread out and stretches go bare
		MaxGap = 7, --@ Studs between two outline points on such a shape past which no foam joins them, so no line cuts across open water
		EdgeLength = 4, --@ Studs of a block's edge cut into one point
		MergeLength = 16, --@ Studs of a straight edge one piece may cover
		Width = 0.7, --@ Studs wide the line is at rest
		Inset = 0.35, --@ Sets how far out the waterline edge lies (0.29 studs at 0.7 wide and 35°): the swell grows inward from that edge, so this keeps even the narrowest swell reaching 0.05 into the object (0.1 left a hairline at the bank)
		Lift = 0.02, --@ Studs the line's outer edge sits above the water; just enough not to flicker with it (`Front` keeps it drawn over)
		Tilt = 35, --@ Degrees the line leans up against the object it rings: the outer edge lies on the water and the inner edge rises into the object, so it reads from a low camera without the gap a raised outer edge left over the water
		Front = 0.5, --@ Studs the line is drawn toward the camera (`Beam.ZOffset`), so the water's textures can't draw over it at a low angle
		Cover = 4, --@ Studs above a foam point looked through for anything solid lying over it (a bank's terrace); covered points get no foam
		Color = Color3.fromRGB(202, 203, 209), --@ Foam colour
		Transparency = 0, --@ Foam transparency
		LightInfluence = 0.5, --@ 1 is lit like the world; 0 keeps its colour at night
		Swell = 0.4, --@ Share of its width the line swells by either side of rest; 0 stands still. It grows up and into the object from a waterline edge that stays put, so swelling never lifts the outer edge off the water
		Period = 2.6, --@ Seconds for one swell and back
		Wave = 24, --@ Studs along the line from one swell to the next
		Rate = 12, --@ Times a second each object's widths are written, spread across frames
		SwellReach = 60, --@ Studs from the player within which lines swell; further out they hold still, where the swell can't be seen
	},
} :: Types.Config
