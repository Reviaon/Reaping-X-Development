return {
	Path = { "Storage", "Particles", "MovementVFX", "Swimming", "Splash" }, --@ Under ReplicatedStorage: the spray and sound thrown on arrival
	Timeout = 10,
	Life = 3, --@ Seconds before the copy is taken away
	EmitAttribute = "EmitCount", --@ Burst per emitter, authored on it
	EmitCount = 1,
	Size = NumberRange.new(0.1, 1), --@ Least and most a sender's `Size` may scale the spray (sizes, speeds and bursts); a sender's `Pitch` sets the sound's speed. A body's splash sends neither
	Stray = NumberRange.new(0.86, 1.16), --@ Times that speed, drawn again for every splash, so no two sound the same: a body going in or out, an arrow, a thrown weapon, a turret round
	Skip = { --@ The kit's flat 3D ripples, left out now that the Entry sheet draws the ring on the water
		["Water Surface Ripple"] = true,
		Emit1 = true,
		Water15 = true, --@ And its two thin sheets of spray: the `Splashes` crown stands there now
		Water34 = true,
	},
	--@ The water thrown up is the `Splashes` kind named like the ripple, sized the same way; a sender with no ripple can name one in `Splash`
	Ripple = "Entry", --@ Ripples kind laid on the water; "" for none. A sender's `Ripple` picks another (an exit sends "Exit"), and its `Volume` scales the sound
	RippleScale = NumberRange.new(0.75, 1.4), --@ Least and most the sheet is sized against its own footprint, picked by the arrival's `Scale` (Entry: a dive leap about 11.6 studs, a hard fall up to 19.6)
}
