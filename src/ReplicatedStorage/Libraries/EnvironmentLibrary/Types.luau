export type Time = {
	From: number,
	To: number,
	Order: number,
}

export type Timed<T> = T | { [string]: T }

export type Layer = {
	Lighting: string?,
	Sounds: Timed<string>?,
	Visuals: Timed<{ string }>?,
}

export type Arena = Layer & {
	Map: string?,
	Lighting: string,
	DayLength: number,
	StartHour: number,
}

export type Zone = Layer & {
	Priority: number?,
}

export type Attributes = {
	Arena: string,
	Time: string,
	Epoch: string,
	Length: string,
	ZoneTag: string,
	Zone: string,
}

return {}
