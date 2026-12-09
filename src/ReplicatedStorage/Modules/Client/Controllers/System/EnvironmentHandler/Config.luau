local Types = require("./Types")

return {
	Presets = { "Storage", "Lighting" }, --@ Under ReplicatedStorage; one folder per lighting set, one preset per time of day
	Fade = TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), --@ Crossfade between presets
	ClockOwned = { ClockTime = true }, --@ Lighting values a preset never sets; the clock writes them every frame

	SkyFade = TweenInfo.new(8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), --@ Crossfade between skies; slower than the lighting, so clouds gather before the rain
	WindStep = 0.1, --@ Seconds between wind writes; every write wakes whatever reads the wind
	WindPeriod = 7, --@ Seconds one gust cycle takes
	WindWrap = 100000, --@ Seconds of server time the gust clock wraps at; noise read at the raw server time loses its fraction and stops moving
	WindSeed = 17.3, --@ Where in the noise gusts are read; the same on every client, so all see one wind
	Sky = { --@ Defaults for any key an arena's `Sky` leaves out
		Cover = 0.5, --@ Share of the sky the Terrain clouds cover
		Density = 0.3, --@ How thick the clouds are
		Color = Color3.fromRGB(255, 255, 255), --@ The clouds' tint
		Wind = {
			Speed = 4, --@ Studs a second; `GlobalWind` is the heading times this (grass, clouds, wind-driven particles)
			Power = 0.3, --@ 0–1, how hard foliage bends
			Direction = Vector3.new(1, 0, 0), --@ Which way it blows, flattened
			Gust = 0.25, --@ Share speed and power wander either side of their values
			Sway = 10, --@ Degrees the heading wanders either side
		},
	},

	Sway = { --@ Foliage the wind moves, through `GlobalFunctions.WindShake`, by CollectionService tag on the map's parts
		Speed = 2.5, --@ WindShake speed per stud a second of wind (a breeze of 6 shakes at 15)
		Turn = 3, --@ Degrees the wind must turn before foliage is re-aimed; re-aiming costs a CFrame per part
		Least = 0.5, --@ Share of each class's reach kept at the lowest detail
		Classes = {
			WindTree = { Power = 1, Speed = 1, Distance = 160 }, --@ Tree leaves and ferns
			WindFoliage = { Power = 0.8, Speed = 1.3, Distance = 100 }, --@ Bushes and flowers; bushes collide, so kept gentler
		},
	},

	Grass = { --@ Grass tufts sway about their base every frame, UFG's GrassLayer way: a smooth swing rolling across with the wind, pushed aside where walked through
		Tag = "WindGrass", --@ CollectionService tag on the map's grass parts (upright; each leans about its bottom centre)
		Reach = 40, --@ Studs from the character within which grass moves; past it, it stands still
		Least = 0.5, --@ Share of the reach kept at the lowest detail
		Cell = 16, --@ Studs per grid cell the tufts are filed in, so only cells in reach are visited
		Fade = 8, --@ Studs at the edge of the reach over which the wind's lean fades out, so a tuft crossing it doesn't pop
		Step = 0.25, --@ Degrees a tuft's lean must change before it's moved again; each move costs a render update
		Shadows = false, --@ Whether tufts cast shadows; off, since a moving shadow caster redraws shadows every frame
		CalmPower = 0.35, --@ The `WindPower` `Lean` is set for (the Forest's breeze); more wind leans further
		CalmSpeed = 6, --@ The `WindSpeed` `Rate` is set for; faster wind swings faster
		Lean = 6, --@ Degrees a tuft leans with the wind at `CalmPower`
		Bias = 0.45, --@ Share of that lean held steady, the rest swinging, so grass bends with the wind rather than about upright
		Rate = 1.8, --@ Radians a second the swing moves at `CalmSpeed`
		Wave = 0.12, --@ Swing phase per stud along the sky's steady heading (not the gusting one, whose wobble far from the origin scrambles the phase), so gusts roll across the grass
		PushRadius = 4, --@ Studs from the character a tuft is pushed aside within
		PushHeight = 4, --@ Studs above or below the character's feet a tuft may be and still be pushed
		PushLean = 55, --@ Degrees a tuft leans right at the character
		Give = 7, --@ How quickly a tuft gives way when walked into
		Return = 1.6, --@ Seconds it takes to stand back up and hand back to the wind
		Flat = 0.3, --@ Share of its height a tuft keeps when a runner flattens it (the server stamps `Trampled`), squashed down from the top onto the ground
		Dark = 0.55, --@ Share of its colour a fully flattened tuft keeps, so a trail reads as darker grass
		FlatFall = 0.25, --@ Seconds a tuft takes to go flat
		FlatHold = 45, --@ Seconds it stays flat, so whoever comes after can see someone ran through
		FlatRise = 20, --@ Seconds it takes to stand back up to its full height and colour
		FlatStep = 0.02, --@ Change in flatness before a tuft is resized again; each resize is a render update
	},

	ZonePoll = 0.25, --@ Seconds between checks of which zone the player stands in
	SoundFade = 3, --@ Seconds an ambience fades in and out over
	DuckGroup = "Environment", --@ SoundGroup lowered while a weather's sound plays (the arena's and zones' ambience)
	Duck = 0.5, --@ Share of that group's volume kept under a weather sound when the weather names no `Duck`

	Visuals = { "Storage", "Particles", "EnvironmentVFX" }, --@ Under ReplicatedStorage; ambient VFX models named in `Visuals`
	VisualsFolder = { "World", "Visuals" }, --@ Under Workspace; where live ambient VFX are kept
	VisualLinger = 4, --@ Seconds a switched-off VFX stays for its particles to die out

	Properties = { --@ What a preset's effect hands its live twin, per class (Luau can't list an instance's properties)
		Atmosphere = { "Color", "Decay", "Density", "Glare", "Haze", "Offset" },
		BloomEffect = { "Enabled", "Intensity", "Size", "Threshold" },
		BlurEffect = { "Enabled", "Size" },
		ColorCorrectionEffect = { "Brightness", "Contrast", "Enabled", "Saturation", "TintColor" },
		ColorGradingEffect = { "Enabled", "TonemapperPreset" },
		DepthOfFieldEffect = { "Enabled", "FarIntensity", "FocusDistance", "InFocusRadius", "NearIntensity" },
		SunRaysEffect = { "Enabled", "Intensity", "Spread" },
		Sky = { "CelestialBodiesShown", "MoonAngularSize", "MoonTextureId", "SkyboxBk", "SkyboxDn",
			"SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "StarCount", "SunAngularSize", "SunTextureId" },
	},
} :: Types.Config
