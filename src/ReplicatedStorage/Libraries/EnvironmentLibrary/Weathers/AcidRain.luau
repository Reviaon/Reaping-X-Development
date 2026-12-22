return {
	Lighting = "Acid Rain", --@ Set under `Storage.Lighting`, one preset per time of day, stacked over the arena's
	Effects = { --@ Client effects by name, each with settings over its Config defaults
		Rain = { Kit = "AcidRain", Rate = 900, Radius = 45 }, --@ 900 a second over 45 studs matches the authored rig's density and reach
	},
	Sky = { Cover = 0.9, Density = 0.7, Color = Color3.fromRGB(175, 205, 150), Wind = { Speed = 8, Power = 0.45, Gust = 0.3 } }, --@ Sickly green overcast
	Sounds = "Weather.Rain.Light", --@ Looped SoundLibrary path, played over the arena's track
	Duck = 0.45, --@ Share of the arena's ambience volume kept while this weather's sound plays
	Body = "AcidRain", --@ Body effect under `Storage.Particles.WeatherVFX.Bodies` shown on anyone under open sky
	Douses = 1 / 12, --@ Share of a fire under open sky it puts out each second: a campfire is out in 12 seconds
	Duration = { 90, 150 }, --@ Seconds a rolled spell lasts, picked between these
}
