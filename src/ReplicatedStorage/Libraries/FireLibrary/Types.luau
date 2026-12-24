export type Light = {
	Color: Color3,
	Range: number,
	Brightness: number,
	Flicker: number,
}

export type Streaks = {
	Width: number,
	Layers: { [string]: { [string]: any } },
}

export type Shade = { Color: ColorSequence, LightInfluence: number }

export type Entry = {
	Box: boolean,
	Layers: { [string]: { [string]: any } },
	Light: Light?,
	Streaks: Streaks?,
	Catch: { [string]: number }?,
	After: { Layer: string, Seconds: number }?,
	Night: { [string]: Shade }?,
	Sink: number,
	Stand: number?,
}

return {}
