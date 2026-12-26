local RABBITS = {
	Near = 2, --@ Groups kept within reach of each player (the group size is the mob's own `spawn.group`)
	Most = 12, --@ Groups in the whole arena
	Range = NumberRange.new(70, 180), --@ Studs from a player a group is let go, out of their sight
	Every = 2, --@ Seconds between groups let go
	Apart = 100, --@ Studs it's let go from every other kind of mob and their homes; between two kinds the larger `Apart` counts
	Cover = { --@ Let go hidden in cover, with home out in the open, so they hop out of it
		Tags = { WindGrass = 3, WindFoliage = 1 }, --@ CollectionService tags on the map that count as cover, by weight
		Share = 0.8, --@ Share of groups let go in cover; the rest anywhere
		Spread = 3, --@ Studs from a cover part the group's spot may be (from the edge, for water)
		Out = NumberRange.new(26, 40), --@ Studs from the cover their home is; past `wander_radius` (22), so they set off for it at once; leave out to keep home where they're let go
		Open = 8, --@ Studs of no cover round a home for it to count as open; goes with `Out`
	},
}

local FROGS = {
	Near = 1, --@ One group (1–2 frogs) within reach of each player
	Most = 6, --@ Groups in the whole arena
	Range = NumberRange.new(70, 180), --@ Studs from a player a group is let go, out of their sight
	Every = 6, --@ Seconds between groups let go
	Apart = 100, --@ Studs it's let go from every other kind of mob
	Cover = { --@ Let go by water first, else in grass or bushes; home is where they're let go
		Tags = { Water = 4, WindGrass = 1, WindFoliage = 1 }, --@ CollectionService tags they're let go near, by weight; with no water in reach they go to grass
		Share = 0.85, --@ Share of groups let go near these; the rest anywhere
		Spread = 6, --@ Studs out from the water's edge, or from a grass or bush part
	},
}

local SNAKES = {
	Near = 2, --@ Snakes kept within reach of each player; each lies alone (`spawn.group` 1)
	Most = 10, --@ Snakes in the whole arena
	Range = NumberRange.new(60, 180), --@ Studs from a player one is let go, out of their sight
	Every = 5, --@ Seconds between snakes let go
	Apart = 100, --@ Studs it's let go from every other kind of mob
	Cover = { --@ Let go lying in the grass, throughout it; home is where they're let go, so they keep to it
		Tags = { WindGrass = 1 }, --@ CollectionService tags they're let go in
		Share = 1, --@ Share let go in the grass; the rest anywhere
		Spread = 2, --@ Studs from a grass part
	},
}

local WOLVES = {
	Near = 1, --@ One pack within reach of each player
	Most = 4, --@ Packs in the whole arena
	Range = NumberRange.new(120, 220), --@ Further out, so a pack finds you rather than appearing on you
	Every = 20, --@ Seconds between packs let go
	Apart = 130, --@ Studs it's let go from every other kind of mob
}

local WOLVES_BY_DAY = {
	Near = 1, --@ One pack within reach of each player
	Most = 2, --@ Packs in the whole arena; fewer than at night
	Range = NumberRange.new(120, 220), --@ Further out, so a pack finds you rather than appearing on you
	Every = 45, --@ Seconds between packs let go
	Apart = 130, --@ Studs it's let go from every other kind of mob
}

return {
	Map = "Forest Arena", --@ Map folder under `ServerStorage.Maps.Arenas`, built in chunks
	Lighting = "Forest Arena", --@ Folder under `Storage.Lighting`; one preset per time of day
	Sounds = "Environment.Arenas.Forest", --@ Looped SoundLibrary path for the arena: OST and ambience in one track
	Swarms = { Night = { "Fireflies" } }, --@ `Swarms` modules flown round the player, by time of day: fireflies come out at night only
	Wildlife = { Day = { "Butterflies" } }, --@ `Wildlife` modules flown round the players, by time of day: butterflies by day only
	Habitat = { --@ Where wildlife and mobs may be: inside the map's disaster zones, so the start area at the centre, which none of them touch, stays empty
		Zones = "ForestClockDisasterZones", --@ Folder in the map whose parts are the zones (the twelve clock sectors)
		Margin = 60, --@ Studs a spot must keep inside the zones to let anything go there, so nothing wanders or flees into the start area
		Keep = 20, --@ Studs outside the start area's edge mobs stop at: a hunter gives up on anyone past it and turns back, and none follows anyone in
	},
	Mobs = { --@ Mobs kept round the players, by time of day, then MobLibrary name
		Day = { Rabbit = RABBITS, Frog = FROGS, Snake = SNAKES, Wolf = WOLVES_BY_DAY },
		Night = { Rabbit = RABBITS, Snake = SNAKES, Wolf = WOLVES },
	},
	Supplies = { --@ What lies on the ground to collect, by `SupplyLibrary` name (`SupplyService/Scatter`)
		Rock = {
			Each = NumberRange.new(0, 2), --@ In each square of the arena, 64 studs a side
			Near = { "Stone" }, --@ Map parts it lies by; a square with none of them gets none,
			Reach = NumberRange.new(1, 7), --@ this many studs off one
			Loose = 0.15, --@ but for this share, laid anywhere
		},
		Stick = {
			Each = NumberRange.new(0, 3),
			Near = { "Trunk" },
			Reach = NumberRange.new(2, 12),
			Loose = 0.05,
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
	Disasters = { --@ What strikes a sector of the clock during a match (`DisasterService`), one at a time
		Zones = "ForestClockDisasterZones", --@ Folder in the map holding a folder of parts for each sector
		Pool = { Wildfire = 1 }, --@ Weights by `Disasters` module name
		First = NumberRange.new(120, 150), --@ Seconds from the start of a match to the first
		Gap = NumberRange.new(100, 160), --@ Seconds from the end of one to the next
		Refuge = 440, --@ Studs from the centre nothing comes within; the start area ends at 385
		Edge = 1950, --@ Studs from it nothing starts past
		Turn = -1, --@ Sectors on from the last each one strikes. The zones are numbered anticlockwise seen from above, so -1 goes round clockwise
	},
	Border = { --@ The shell round the arena (`BorderService`)
		Radius = 2100, --@ Studs from the start platforms' middle; the clock zones reach 2,076, and 99.5% of the map's parts are within 1,856
	},
}
