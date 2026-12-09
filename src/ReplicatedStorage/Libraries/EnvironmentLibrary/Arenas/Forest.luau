return {
	Map = "Forest Arena", --@ Map folder under `ServerStorage.Maps.Arenas`, built in chunks
	Lighting = "Forest Arena", --@ Folder under `Storage.Lighting`; one preset per time of day
	Sounds = "Environment.Arenas.Forest", --@ Looped SoundLibrary path for the arena: OST and ambience in one track
	DayLength = 960, --@ Real seconds for a whole day
	StartHour = 8, --@ Hour the clock reads when this arena starts
	Sky = { --@ Terrain clouds and the wind; a weather's `Sky` changes only the keys it names
		Cover = 0.55, --@ Share of the sky the clouds cover
		Density = 0.35, --@ How thick they are
		Color = Color3.fromRGB(255, 255, 255), --@ Their tint
		Wind = { Speed = 6, Power = 0.35, Direction = Vector3.new(1, 0, 0.35), Gust = 0.3, Sway = 12 }, --@ A light breeze; see `EnvironmentHandler.Config.Sky`
	},
	Weather = { --@ What weather can roll here
		Pool = { Rain = 2, Thunderstorm = 1, AcidRain = 1 }, --@ Weights by `Weathers` module name
		Interval = 240, --@ Seconds between rolls
		Chance = 0.25, --@ Share of rolls that bring weather; the rest stay clear
	},
}
