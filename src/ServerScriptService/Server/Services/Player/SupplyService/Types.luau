export type Spot = {
	Item: string,
	Surface: CFrame,
	Lying: PVInstance?,
}

export type Cell = {
	Middle: Vector3,
	Spots: { Spot },
}

export type ScatterSettings = {
	Every: number,
	Cell: number,
	Show: number,
	Hide: number,
	Most: number,
	Tall: number,
	Tries: number,
	Over: number,
	Depth: number,
	Level: number,
}

export type Config = {
	Redraw: number,
	RigPart: string,
	Scatter: ScatterSettings,
}

return {}
