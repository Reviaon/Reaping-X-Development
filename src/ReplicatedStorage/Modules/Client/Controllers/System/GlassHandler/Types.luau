export type Piece = {
	Centre: Vector2,
	Size: Vector2,
	Diagonal: boolean,
}

export type Shard = {
	Parts: { BasePart },
	Born: number,
	Life: number,
	Shown: number,
}

export type Config = {
	Folder: { string },
	View: number,
	Pattern: {
		Small: number,
		Large: number,
		Reach: number,
		Split: NumberRange,
		Most: number,
		Diagonal: number,
		Least: number,
	},
	Throw: {
		Carry: number,
		Falloff: number,
		Spread: number,
		Out: number,
		Spin: number,
		Most: number,
	},
	Sound: {
		Path: string,
		Pitch: NumberRange,
	},
	Material: Enum.Material,
	Life: NumberRange,
	Fade: number,
	Live: number,
	Group: string,
}

return {}
