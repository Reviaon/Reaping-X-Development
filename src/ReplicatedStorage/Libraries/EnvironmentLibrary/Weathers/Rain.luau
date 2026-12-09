return {
	Lighting = "Rain", --@ Set under `Storage.Lighting`, one preset per time of day, stacked over the arena's
	Effects = { --@ Client effects by name, each with settings over its Config defaults
		Rain = { Kit = "Rain", Rate = 1180, Radius = 45 }, --@ 1180 a second over 45 studs matches the authored rig's density
	},
	Body = "Wet", --@ Body effect under `Storage.Particles.WeatherVFX.Bodies` shown on anyone under open sky
	Duration = { 120, 210 }, --@ Seconds a rolled spell lasts, picked between these
}
