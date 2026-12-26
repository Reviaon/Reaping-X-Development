export type Host = {
	Part: BasePart,
	Offset: CFrame,
}

export type Hang = {
	Piece: BasePart,
	Name: string,
	Limb: BasePart,
	Offset: CFrame,
	Container: Model,
	Host: Host?,
	Pivot: Vector3?,
	Sway: string?,
}

export type Config = {
	Centre: string,
	LimbAttribute: string,
	DefaultLimb: string,
	BodyLimbs: { string },
	BodyTimeout: number,
	Pivot: string,
	Joint: string,
	SwayTag: string,
	SwayAttribute: string,
	Weapon: string,
	Item: string,
}

return {}
