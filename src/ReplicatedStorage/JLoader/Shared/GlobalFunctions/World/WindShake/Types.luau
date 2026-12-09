export type Class = {
	Power: number,
	Speed: number,
	Distance: number,
}

export type Record = {
	Class: Class,
	Group: string,
	Key: Vector3,
	Origin: CFrame,
	Pivot: CFrame,
	PivotInverse: CFrame,
	Seed: number,
	AxisWind: Vector3?,
	Pivoted: CFrame?,
	LocalWind: Vector3?,
	Axis: Vector3?,
}

export type Config = {
	License: string,
	VoxelSize: number,
	Refresh: number,
	Slower: number,
	Amplitude: number,
	Frequency: number,
}

return {}
