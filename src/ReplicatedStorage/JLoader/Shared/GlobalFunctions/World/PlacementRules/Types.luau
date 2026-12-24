export type Entry = {
	Label: string?,
	Model: string?,
	Icon: string?,
	Range: number?,
	MaxSlope: number?,
	Clearance: number?,
	Inset: number?,
	Facing: number?,
	Sink: number?,
	Fuel: number?,
	Signal: string?,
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
	Sink: number,
	Fuel: number?,
	Signal: string?,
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
		Sink: number,
	},
	Snug: number,
	Ignored: {
		Surface: { { string } },
		Overlap: { { string } },
	},
}

return {}
