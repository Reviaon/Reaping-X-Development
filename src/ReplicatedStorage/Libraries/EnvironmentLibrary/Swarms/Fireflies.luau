local Types = require("../Types")

return {
	Asset = "FireFly", --@ Part under Storage.Particles.EnvironmentVFX (UFG's): a glowing speck with a light, emitters and a trail; its light sits dark until it glows
	ClearOnly = true, --@ Only under a clear sky; any weather sends them in

	Bunches = 5, --@ Knots kept round the player at full detail
	Least = 0.4, --@ Share of the knots (and passers-by) kept at the lowest detail
	BunchSize = NumberRange.new(4, 6), --@ Fireflies in one knot, rolled per knot
	BunchRadius = 7, --@ Studs across which one knot is scattered
	BunchHeight = NumberRange.new(1.5, 7), --@ Studs over the ground (or the water) one floats at

	SpawnNear = 22, --@ A new knot is never closer than this, so none fades in on top of the player
	SpawnFar = 75, --@ Nor further than this, so it fades in where it can be seen
	RecallDistance = 110, --@ Past this a knot fades out and is hung again somewhere nearer
	FadeTime = 1.4, --@ Seconds a knot takes to fade in or out

	FloatRadius = 1.6, --@ Studs one wanders from its own anchor, on noise so it drifts rather than jitters
	FloatSpeed = 0.25, --@ How fast that wander travels

	EmitInterval = NumberRange.new(2.5, 8), --@ Seconds between one firefly's glows
	EmitTime = 1.1, --@ Seconds a glow takes, out and back
	EmitRange = 2.5, --@ Light range at the peak of one; at 6 they lit the ground like lamps
	EmitBrightness = 3, --@ Light brightness at the peak
	EmitIdle = 0.22, --@ Share of the dust's brightness kept between glows; the dust streams always and swells with the light

	ScatterDistance = 7, --@ Studs from any player within which one is pushed aside (players crossing a knot give themselves away to anyone watching)
	ScatterStrength = 6, --@ Studs one is pushed at the very centre
	ScatterSpeed = 6, --@ How quickly it gives way
	ScatterReturn = 1.8, --@ Seconds it takes to settle back

	Travellers = 2, --@ Passers-by crossing near the player, belonging to no knot; rare on purpose
	TravelSpeed = NumberRange.new(2.5, 5), --@ Studs a second
	TravelLife = NumberRange.new(14, 26), --@ Seconds one is out before it fades
	TravelFade = 2.2, --@ Seconds it takes to arrive and to leave
	TravelNear = 35, --@ Studs out one comes in from, already moving by the time it can be watched
	TravelFar = 90,
	TravelHeight = NumberRange.new(2, 9),
	TravelOffset = NumberRange.new(4, 26), --@ Studs off the player its path passes; 0 would aim them at the player
	TravelWander = 2.4, --@ Studs it drifts either side as it goes

	ClearRadius = 0.5, --@ Studs of room one wants round it (one query at spawn, against things you'd stand on)
	ClearTries = 4, --@ Spots tried for one before it's left out
	TravelClearEvery = 0.5, --@ Seconds between a passer-by's looks ahead; one flying into something fades out

	GroundHeight = 200, --@ Studs above a spot the ground ray starts
	GroundDepth = 400, --@ And how far down it looks
} :: Types.Swarm
