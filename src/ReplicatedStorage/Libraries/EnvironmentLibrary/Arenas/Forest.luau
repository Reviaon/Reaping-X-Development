return {
	Map = "Forest Arena", --@ Map folder under `ServerStorage.Maps.Arenas`, built in chunks
	Lighting = "Forest Arena", --@ Folder under `Storage.Lighting`; one preset per time of day
	Sounds = "Environment.Arenas.Forest", --@ Looped SoundLibrary path for the arena: OST and ambience in one track
	DayLength = 960, --@ Real seconds for a whole day
	StartHour = 8, --@ Hour the clock reads when this arena starts
	Weather = { --@ What weather can roll here
		Pool = { Rain = 2, Thunderstorm = 1, AcidRain = 1 }, --@ Weights by `Weathers` module name
		Interval = 240, --@ Seconds between rolls
		Chance = 0.25, --@ Share of rolls that bring weather; the rest stay clear
	},
}
