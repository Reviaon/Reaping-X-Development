return {
	Lighting = "Acid Rain", --@ Set under `Storage.Lighting`, one preset per time of day, stacked over the arena's
	Effects = { --@ Client effects by name, each with settings over its Config defaults
		Rain = { Kit = "AcidRain", Rate = 900, Radius = 45 }, --@ 900 a second over 45 studs matches the authored rig's density and reach
	},
	Body = "AcidRain", --@ Body effect under `Storage.Particles.WeatherVFX.Bodies` shown on anyone under open sky
	Duration = { 90, 150 }, --@ Seconds a rolled spell lasts, picked between these
}
