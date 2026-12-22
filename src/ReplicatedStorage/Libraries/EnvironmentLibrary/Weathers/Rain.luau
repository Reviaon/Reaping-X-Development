return {
	Lighting = "Rain", --@ Set under `Storage.Lighting`, one preset per time of day, stacked over the arena's
	Effects = { --@ Client effects by name, each with settings over its Config defaults
		Rain = { Kit = "Rain", Rate = 1180, Radius = 45 }, --@ 1180 a second over 45 studs matches the authored rig's density
		Swell = { Strength = 0.45 }, --@ Stylized water picks up to a bit under half a storm; the look is in `WeatherHandler.Config.Swell` and each water preset
	},
	Sky = { Cover = 0.85, Density = 0.6, Color = Color3.fromRGB(190, 195, 205), Wind = { Speed = 10, Power = 0.5, Gust = 0.35 } }, --@ Grey overcast and a steadier breeze
	Sounds = "Weather.Rain.Light", --@ Looped SoundLibrary path, played over the arena's track
	Duck = 0.45, --@ Share of the arena's ambience volume kept while this weather's sound plays
	Body = "Wet", --@ Body effect under `Storage.Particles.WeatherVFX.Bodies` shown on anyone under open sky
	Douses = 1 / 12, --@ Share of a fire under open sky it puts out each second: a campfire is out in 12 seconds
	Duration = { 120, 210 }, --@ Seconds a rolled spell lasts, picked between these
}
