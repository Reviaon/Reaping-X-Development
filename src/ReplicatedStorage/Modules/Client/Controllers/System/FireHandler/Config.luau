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

	Prompt = {
		Action = "Light arrow",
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
