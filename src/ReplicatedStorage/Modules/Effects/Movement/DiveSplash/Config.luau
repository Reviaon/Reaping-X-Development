return {
	Range = 200, --@ Studs from the camera past which a dive isn't drawn
	Scale = NumberRange.new(0.3, 3), --@ Least and most a splash may be sized; a sender's `Carry` (a Vector3) adds level speed to every droplet, so a leap out flings them along

	Droplets = 14, --@ Droplets thrown up; 0 for none (the ring on the water is WaterSplash's Entry sheet)
	Droplet = { "Storage", "Particles", "MovementVFX", "Swimming", "Droplet" }, --@ Under ReplicatedStorage
	DropletTimeout = 10,
	DropletReach = 0.8, --@ Studs from the entry a droplet may start, times the scale
	DropletSpeed = NumberRange.new(16, 26), --@ Studs a second upward
	DropletSpread = NumberRange.new(3, 9), --@ Studs a second outward
	DropletGravity = 70,
	DropletSize = NumberRange.new(1.5, 3.5), --@ Times the droplet part's own size
	DropletLife = 1.6, --@ Seconds before one still in the air is taken away
	Ripple = "Drip", --@ Ripples kind laid where a droplet falls back onto the water; "" for none
	RippleScale = NumberRange.new(0.35, 0.65), --@ Picked per droplet, against the sheet's own footprint
	RippleChance = 1, --@ Share of landing droplets that draw one
}
