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

export type Schedule = {
	Pool: { [string]: number },
	Interval: number,
	Chance: number,
	Start: string?,
}

export type Wind = {
	Speed: number?,
	Power: number?,
	Direction: Vector3?,
	Gust: number?,
	Sway: number?,
}

export type Sky = {
	Cover: number?,
	Density: number?,
	Color: Color3?,
	Wind: Wind?,
}

export type Arena = Layer & {
	Map: string?,
	Lighting: string,
	DayLength: number,
	StartHour: number,
	Sky: Sky?,
	Weather: Schedule?,
}

export type Strikes = {
	Every: { number },
	Radius: number,
	Near: number,
}

export type Weather = Layer & {
	Effects: { [string]: { [string]: any } }?,
	Body: string?,
	Duck: number?,
	Sky: Sky?,
	Strikes: Strikes?,
	Times: { string }?,
	Duration: { number },
}

export type Zone = Layer & {
	Priority: number?,
}

export type Overlay = {
	Lighting: string?,
	Sounds: string?,
	Muffle: boolean?,
	Fade: number?,
	SoundIn: number?,
	SoundOut: number?,
}

export type Trample = {
	Speed: number,
	Footprint: number,
	Height: number,
	Reach: number,
}

export type Attributes = {
	Arena: string,
	Time: string,
	Epoch: string,
	Length: string,
	ZoneTag: string,
	Zone: string,
	Weather: string,
	WeatherStart: string,
	WeatherEnd: string,
	Weathered: string,
	Trampled: string,
	WindSpeed: string,
	WindPower: string,
	WindDirection: string,
}

return {}
