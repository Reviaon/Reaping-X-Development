export type Point = {
	WorldPosition: Vector3,
	WorldAxis: Vector3,
}

export type Look = {
	Enabled: boolean,
	Curve0: number,
	Curve1: number,
	MinRadius: number,
	MaxRadius: number,
	Frequency: number,
	AnimationSpeed: number,
	Thickness: number,
	MinThickness: number,
	MaxThickness: number,
	MinTransparency: number,
	MaxTransparency: number,
	PulseSpeed: number,
	PulseLength: number,
	FadeLength: number,
	ContractFrom: number,
	Color: Color3 | ColorSequence,
	ColorSpeed: number,
}

export type Bolt = Look & {
	From: Point,
	To: Point,
	Started: number,
	Destroy: (self: Bolt) -> (),
	_Parts: { BasePart },
	_Cache: any,
	_Seed: number,
	_Index: number,
	_Hidden: boolean,
	_Destroyed: boolean,
}

export type Config = {
	Cache: number,
	Segments: number,
	Defaults: Look,
}

return {}
