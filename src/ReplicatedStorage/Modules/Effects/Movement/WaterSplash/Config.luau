return {
	Path = { "Storage", "Particles", "MovementVFX", "Swimming", "Splash" }, --@ Under ReplicatedStorage: the spray and sound thrown on arrival
	Timeout = 10,
	Life = 3, --@ Seconds before the copy is taken away
	EmitAttribute = "EmitCount", --@ Burst per emitter, authored on it
	EmitCount = 1,
	Skip = { --@ The kit's flat 3D ripples, left out now that the Entry sheet draws the ring on the water
		["Water Surface Ripple"] = true,
		Emit1 = true,
	},
	Ripple = "Entry", --@ Ripples kind laid on the water; "" for none. A sender's `Ripple` picks another (an exit sends "Exit"), and its `Volume` scales the sound
	RippleScale = NumberRange.new(0.75, 1.4), --@ Least and most the sheet is sized against its own footprint, picked by the arrival's `Scale` (Entry: a dive leap about 11.6 studs, a hard fall up to 19.6)
}
