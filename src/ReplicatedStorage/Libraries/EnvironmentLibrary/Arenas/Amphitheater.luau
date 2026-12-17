return {
	Map = "Capitol Amphitheater Arena", --@ Map folder under `ServerStorage.Maps.Arenas`, built in chunks
	Lighting = "Amphitheater Arena", --@ Folder under `Storage.Lighting`; one preset per time of day
	DayLength = 960, --@ Real seconds for a whole day
	StartHour = 8, --@ Hour the clock reads when this arena starts
	Border = { --@ The shell round the arena (`BorderService`)
		Radius = 330, --@ Studs from the start platforms' middle; 98% of the map's parts are within 306
	},
}
