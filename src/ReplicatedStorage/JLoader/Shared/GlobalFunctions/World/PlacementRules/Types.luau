export type Entry = {
	Label: string?,
	Model: string?,
	Icon: string?,
	Range: number?,
	MaxSlope: number?,
	Clearance: number?,
	Inset: number?,
	Facing: number?,
}

export type Spec = {
	Name: string,
	Label: string,
	Model: string,
	Icon: string?,
	Range: number,
	MaxSlope: number,
	Clearance: number,
	Inset: number,
	Facing: number,
}

export type Footprint = {
	Size: Vector3,
	Base: CFrame,
}

export type Problem = "Missing" | "Slope" | "Floating" | "Water" | "Blocked" | "Reach"

export type Config = {
	Library: { string },
	Models: { string },
	Attribute: string,
	Item: string,
	Status: string,
	Folder: { string },
	PlacedAt: string,
	Defaults: {
		Range: number,
		MaxSlope: number,
		Clearance: number,
		Inset: number,
		Facing: number,
	},
	Snug: number,
	Ignored: {
		Surface: { { string } },
		Overlap: { { string } },
	},
}

return {}
