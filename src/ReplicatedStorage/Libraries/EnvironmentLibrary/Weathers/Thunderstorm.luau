return {
	Lighting = "Thunderstorm", --@ Set under `Storage.Lighting`, one preset per time of day, stacked over the arena's
	Effects = { --@ Client effects by name, each with settings over its Config defaults
		Rain = { Kit = "Thunderstorm", Rate = 1300, Radius = 45 }, --@ 1300 a second over 45 studs matches the authored rig's density
	},
	Visuals = { "ThunderstormGusts" }, --@ Camera-following models under `Storage.Particles.EnvironmentVFX`, added to the arena's
	Body = "Wet", --@ Body effect under `Storage.Particles.WeatherVFX.Bodies` shown on anyone under open sky
	Duration = { 90, 150 }, --@ Seconds a rolled spell lasts, picked between these
}
