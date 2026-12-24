return {
	MaxInFlight = 4,
	WaypointMargin = 1.5,
	Walkable = 0.6, --@ A face that points up at least this much is a slope, not something in the way
	Girth = 0.8, --@ Share of a mob's width that has to fit through
	Look = 7, --@ Studs past its own reach it looks while going straight at something
	Early = 0.5, --@ Seconds at its speed it looks further ahead by
	Near = 2, --@ Closer than this it just goes
	Spare = 3, --@ Studs it stops short of what is in the way
	Fan = { 25, 50, 75, 105 }, --@ Degrees it bends off by to get round, either side, least first
}
