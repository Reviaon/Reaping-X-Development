export type Axis = "X" | "Y" | "Z"

export type Config = {
	Tag: string,
	DryStatuses: { [string]: boolean },
	Tilt: number,
}

export type Top = {
	Normal: Vector3,
	Centre: Vector3,
	Axis: Axis,
}

return {}
