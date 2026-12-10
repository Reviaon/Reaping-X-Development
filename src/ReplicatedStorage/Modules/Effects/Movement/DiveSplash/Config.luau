return {
	Range = 200, --@ Studs from the camera past which a dive isn't drawn
	Scale = NumberRange.new(0.5, 3), --@ Least and most a splash may be sized

	Rings = 3, --@ Rings sent out one after another; one splash costs Rings x Segments parts while it lasts
	RingDelay = 0.13, --@ Seconds between rings
	RingShrink = 0.72, --@ How far each later ring reaches against the one before
	RingTime = 0.9, --@ Seconds a ring takes to spread and fade
	Segments = 16, --@ Parts per ring; more is rounder and costs more
	Radius = NumberRange.new(0.8, 6), --@ Studs a ring starts and ends at
	Width = 0.35, --@ Studs thick a ring's line starts
	WidthEnd = 0.05, --@ Studs thick it thins to
	Height = 0.06, --@ Studs it stands off the water
	Color = Color3.fromRGB(202, 203, 209),
	Material = Enum.Material.SmoothPlastic,
	Transparency = 0.2, --@ What a ring starts at before fading out

	Droplets = 14, --@ Droplets thrown up; 0 for none
	Droplet = { "Storage", "Particles", "MovementVFX", "Swimming", "Droplet" }, --@ Under ReplicatedStorage
	DropletTimeout = 10,
	DropletSpeed = NumberRange.new(16, 26), --@ Studs a second upward
	DropletSpread = NumberRange.new(3, 9), --@ Studs a second outward
	DropletGravity = 70,
	DropletSize = NumberRange.new(1.5, 3.5), --@ Times the droplet part's own size
	DropletLife = 1.6, --@ Seconds before one still in the air is taken away
}
