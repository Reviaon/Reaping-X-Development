export type Axis = "X" | "Y" | "Z"

export type Config = {
	Tag: string,
	DryStatuses: { [string]: boolean },
	Tilt: number,
	Bed: { Reach: number, Slack: number },
}

export type Top = {
	Normal: Vector3,
	Centre: Vector3,
	Axis: Axis,
	Tall: number,
}

return {}
