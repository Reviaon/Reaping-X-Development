export type Frame = {
	Centre: Vector3,
	Radius: number,
	Columns: number,
	Step: number,
	Rise: number,
	Limit: number,
}

export type Cell = {
	Key: number,
	Ends: { Attachment },
	Edge: Beam,
	Fill: Beam,
	Shown: Vector3,
	Placed: boolean,
}

export type Look = {
	column: number,
	row: number,
	edge: number,
	fill: number,
	heat: number,
}

export type Style = "Impact" | "Breach"

export type Strike = {
	Position: Vector3,
	Born: number,
	Strength: number,
	Style: Style,
}

export type Ripple = {
	Speed: number,
	Width: number,
	Rings: number,
	Taper: number,
	Life: number,
	Hold: number,
	Core: number,
	Swell: number,
	FlashLife: number,
	Edge: number,
	Fill: number,
	View: number,
}

export type Source = {
	Direction: Vector3,
	Reach: number,
	Strength: number,
	Film: number,
}

export type Quad = {
	Middle: Vector3,
	East: Vector3,
	North: Vector3,
	Width: number,
	Height: number,
}

export type Config = {
	Folder: { string },
	Cell: number,
	Pole: number,
	MaxCells: number,
	Quantum: number,
	Reveal: {
		Far: number,
		Near: number,
		Reach: number,
		Falloff: number,
	},
	Textures: {
		Edge: string,
		Fill: string,
		Ring: string,
		Flash: string,
		Shimmer: string,
		Grid: string,
	},
	Art: {
		Width: number,
		Height: number,
	},
	Line: {
		Brightness: number,
		Edge: number,
		Fill: number,
		Color: Color3,
		Hot: Color3,
	},
	Idle: {
		Speed: number,
		Spacing: number,
		Width: number,
		Edge: number,
		Fill: number,
		Heat: number,
		Shimmer: number,
		Drift: number,
		Scale: number,
	},
	Film: {
		Gap: number,
		Near: number,
		Curve: number,
		Rings: number,
		Taper: number,
		Fill: number,
		Edge: number,
		Heat: number,
		Throb: number,
		Rate: number,
		Others: boolean,
	},
	Impact: Ripple & { Max: number },
	Breach: Ripple,
	Wall: {
		Margin: number,
		Catch: number,
		Every: number,
		Match: number,
		MatchTime: number,
	},
}

return {}
