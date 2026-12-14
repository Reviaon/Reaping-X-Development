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
	Centre: Vector3,
	Radius: number,
	Pivot: CFrame,
	PivotInverse: CFrame,
	Phase: number,
	Lean: number,
	Flutter: number,
	Gust: number,
	AxisWind: Vector3?,
	Pivoted: CFrame?,
	Across: Vector3?,
	Along: Vector3?,
}

export type Config = {
	License: string,
	VoxelSize: number,
	Amplitude: number,
	Frequency: number,
	Bias: number,
	Wave: number,
	Flutter: number,
	FlutterRate: number,
	Shift: number,
	Fade: number,
	Step: number,
	Near: number,
	Ease: number,
	Gust: number,
}

return {}
