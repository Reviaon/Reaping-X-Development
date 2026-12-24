local Types = require("./Types")

return {
	Look = "Limb", --@ `Libraries/FireLibrary` module drawn on each burning part of a body
	Glow = "Glow", --@ And the one for the light, once for the whole body
	Range = 260, --@ Studs from the camera past which nobody's flames are drawn
	Most = 30, --@ Burning parts drawn at once, over everybody
	Linger = 4, --@ Seconds a body that dies burning keeps burning
	Poll = 0.05, --@ Seconds between looks at who is burning; the flames themselves move every frame

	Grow = 0.7, --@ Seconds a part takes to go from just caught to fully burning
	Least = 0.3, --@ How high it burns as it first catches

	Limb = {
		Volume = 2, --@ Cubic studs of the limb the look was written for: an R6 arm
		Margin = 0.55, --@ Studs smaller than the limb the flames start in, so they don't reach far past it
		Amount = Vector2.new(0.6, 1.8), --@ Least and most flames against that, for smaller and bigger limbs
	},
	Bone = { --@ A mob burns round a bone, in a box sized from the thinnest way through its body
		Share = 0.45,
		Buried = 1.1, --@ Times the box: how far in front of the bone the flames are drawn, so the body doesn't hide them
		Least = 0.35,
		Most = 1.8,
	},

	Drawn = { --@ Fires with a `FireKind`: burning brush and torches, drawn from the pool
		Range = 240, --@ Studs from the camera
		Most = 16, --@ Nearest at once; brush past that still chars and still burns whoever is in it
		Poll = 0.05,
		Swing = 9, --@ Studs a second a wick moves against its holder's body from which its streak shows
		Grow = 1.2, --@ Seconds to full height
		Gain = 0.7, --@ Loudness of one catching, against a body's
		Brush = {
			Loose = { Share = 0.6, Height = 0.55, Buried = 0 }, --@ Grass: share of its width and height the flames rise from
			Solid = { Share = 0.95, Height = 1, Buried = 0.3 }, --@ Bushes, which hide what is inside them: all of it, drawn this share of its width nearer the camera
			Wide = 7, --@ Studs across the look was written for
			Scale = Vector2.new(0.7, 1.5), --@ Least and most size against that
			Amount = Vector2.new(0.6, 1.8), --@ Least and most flames
		},
	},

	Char = { --@ What burning does to grass and bushes, kept for the rest of the match
		Poll = 0.2,
		Step = 0.04, --@ Share between changes; each is a render update
		Bush = 9, --@ Studs high from which any plant leaves a husk, not stubble, as solid bushes always do
		Left = { Grass = Vector3.new(0.8, 0.22, 0.8), Bush = Vector3.new(0.75, 0.5, 0.75) }, --@ Share of its size that is left
		Color = Color3.fromRGB(24, 21, 19),
	},

	Low = { --@ Fires in the world burning down and being put out
		Range = 160, --@ Studs from the camera
		Poll = 0.25,
		Last = 45, --@ Seconds from its end a fire starts to sink
		Least = 0.35, --@ How high it still is as it goes out
		Steps = 12, --@ Heights between the two
		Puff = "Puff", --@ `FireLibrary` look as one goes out
	},

	Signals = { --@ The smoke over a fire that carries `Fire.Config.Signal`, there to be seen from across the arena
		Most = 8, --@ Nearest drawn at once
		Poll = 0.2,
		Lift = 1.6, --@ Studs over the flame's middle it starts, clear of the flame itself
		Last = 45, --@ Seconds from the fire's end it starts to thin
		Least = 0.35, --@ How much of it is left as the fire goes out
		Near = 450, --@ Studs from the camera it is its own size to; past that it widens as the haze takes it
		Widest = 1.8, --@ Times its size, at most
		Clear = 120, --@ At night: studs from the camera the haze starts to take it, and it glows brighter to be seen through that
		Far = 400, --@ Studs it is at its brightest from
		Glow = 16, --@ Times as bright, there
		Dusk = 4, --@ Seconds it takes from its day colours to its night ones, as long as the lighting's own fade
	},

	Prompt = {
		Actions = { Arrow = "Light arrow", Torch = "Light torch", Fire = "Light fire" },
		Object = "Fire",
		Hold = 0.35, --@ Seconds held
		Poll = 0.1, --@ Seconds between looks for a fire in reach
	},

	Hearths = { --@ The crackle of fires in the world
		Range = 60, --@ Studs from the camera one is started at
		Most = 3, --@ Nearest that crackle at once
		Poll = 0.5,
	},

	Sounds = { --@ `SoundLibrary` paths
		Ignite = "Environment.Fire.Ignite",
		Burn = "Environment.Fire.Burn",
		Hearth = "Environment.Fire.Hearth",
		Out = "Environment.Fire.Out", --@ Only when it is put out, not when it burns down
		Fade = 0.4,
	},
} :: Types.Config
