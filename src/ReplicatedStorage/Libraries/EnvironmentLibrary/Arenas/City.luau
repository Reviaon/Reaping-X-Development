return {
	Map = "Abandoned City Arena", --@ Map folder under `ServerStorage.Maps.Arenas`, built in chunks
	Lighting = "Abandoned City Arena", --@ Folder under `Storage.Lighting`; one preset per time of day
	DayLength = 960, --@ Real seconds for a whole day
	StartHour = 8, --@ Hour the clock reads when this arena starts
	Features = { --@ The arena's own map functionality, by name (`FeatureService`): each is a `Kind` (reusable, or this arena's own) run on a match event
		CageDoors = { --@ The cage doors across the coliseum's entrances rise out of the way and vanish as the match starts (Jae)
			Kind = "Gate",
			On = "Start", --@ When the match starts: the tributes are let off their platforms
			Path = { "Main", "Assets", "MAIN ARENA", "MainCentreDetails", "CageDoors" }, --@ Under the map
			Settings = {
				Rise = 16, --@ Studs it rises: past its own 14-stud height, so nothing of it is left in the entrances
				Seconds = 3, --@ Seconds the rise takes, eased in and out
				Fade = 0.35, --@ Share of the rise, at its end, over which it fades to invisible
			},
		},
	},
	Border = { --@ The shell round the arena (`BorderService`)
		Radius = 745, --@ Studs from the start platforms' middle: just inside the city's boundary wall (its inner face is 748–780 out); 95% of the map's parts are within 736
	},
}
