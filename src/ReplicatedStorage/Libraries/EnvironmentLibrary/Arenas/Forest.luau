return {
	Map = "Forest Arena", --@ Map folder under `ServerStorage.Maps.Arenas`, built in chunks
	Lighting = "Forest Arena", --@ Folder under `Storage.Lighting`; one preset per time of day
	Sounds = "Environment.Arenas.Forest", --@ Looped SoundLibrary path for the arena: OST and ambience in one track
	Swarms = { Night = { "Fireflies" } }, --@ `Swarms` modules flown round the player, by time of day: fireflies come out at night only
	Wildlife = { Day = { "Butterflies" } }, --@ `Wildlife` modules flown round the players, by time of day: butterflies by day only
	Habitat = { --@ Where wildlife and mobs may be let go: inside the map's disaster zones, so the start area at the centre, which none of them touch, stays empty
		Zones = "ForestClockDisasterZones", --@ Folder in the map whose parts are the zones (the twelve clock sectors)
		Margin = 60, --@ Studs a spot must keep inside the zones, so nothing wanders or flees into the start area
	},
	Mobs = { --@ Mobs kept round the players, by MobLibrary name; passive ones only for now
		Rabbit = {
			Near = 2, --@ Groups kept within reach of each player (the group size is the rabbit's own `spawn.group`)
			Most = 12, --@ Groups in the whole arena
			Range = NumberRange.new(70, 180), --@ Studs from a player a group is let go, out of their sight
			Every = 2, --@ Seconds between groups let go
		},
	},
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
