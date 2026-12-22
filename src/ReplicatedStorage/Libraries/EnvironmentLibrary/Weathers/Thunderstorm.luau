return {
	Lighting = "Thunderstorm", --@ Set under `Storage.Lighting`, one preset per time of day, stacked over the arena's
	Effects = { --@ Client effects by name, each with settings over its Config defaults
		Rain = { Kit = "Thunderstorm", Rate = 1300, Radius = 45 }, --@ 1300 a second over 45 studs matches the authored rig's density
		Lightning = {}, --@ Draws the server's strikes; the look is in `WeatherHandler.Config.Lightning`
		Surf = {}, --@ Wind-driven chop on open water and spray against rocks and banks; the look is in `WeatherHandler.Config.Surf`
		Swell = { Strength = 1 }, --@ Stylized water swells to a full storm; the look is in `WeatherHandler.Config.Swell` and each water preset
	},
	Strikes = { Every = { 5, 12 }, Radius = 160, Near = 30 }, --@ Server strikes: seconds between, and studs from a random player they land within (and outside)
	Visuals = { "ThunderstormGusts" }, --@ Camera-following models under `Storage.Particles.EnvironmentVFX`, added to the arena's
	Sky = { Cover = 0.95, Density = 0.85, Color = Color3.fromRGB(120, 125, 140), Wind = { Speed = 24, Power = 0.9, Gust = 0.6, Sway = 30 } }, --@ Dark, low cloud and a gale that wanders
	Sounds = "Weather.Rain.Heavy", --@ Looped SoundLibrary path, played over the arena's track
	Duck = 0.3, --@ Share of the arena's ambience volume kept while this weather's sound plays
	Body = "Wet", --@ Body effect under `Storage.Particles.WeatherVFX.Bodies` shown on anyone under open sky
	Douses = 1 / 6, --@ Share of a fire under open sky it puts out each second: a campfire is out in 6 seconds
	Duration = { 90, 150 }, --@ Seconds a rolled spell lasts, picked between these
}
