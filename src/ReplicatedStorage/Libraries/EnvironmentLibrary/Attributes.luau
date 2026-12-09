local Types = require("./Types")

return {
	Arena = "Arena", --@ The arena in force, a module name in `Arenas`
	Time = "TimeOfDay", --@ The band the clock is in, a key in `Times`; written only when it changes
	Epoch = "ClockEpoch", --@ Server time the clock last read midnight
	Length = "DayLength", --@ Real seconds one whole day takes
	ZoneTag = "EnvironmentZone", --@ Tag on a zone's volume part
	Zone = "Zone", --@ Attribute on a zone part: the module name in `Zones`
	Weather = "Weather", --@ The weather in force, a module name in `Weathers`; unset when clear
	WeatherStart = "WeatherStart", --@ Server time the weather began, so every client fades it in from the same moment
	WeatherEnd = "WeatherEnd", --@ Server time the weather is due to end
	Weathered = "Weathered", --@ Status on a character under open sky in a weather with a `Body`, valued with that body effect
} :: Types.Attributes
