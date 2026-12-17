export type Plan = {
	Centre: Vector3,
	CentreTo: Vector3,
	From: number,
	To: number,
	Start: number,
	Finish: number,
}

export type Crossing = {
	Share: number,
	Position: Vector3,
	Inward: Vector3,
}

export type Cause = "Body" | "Projectile" | "Breach"

export type Config = {
	Escape: number,
	Attributes: {
		Active: string,
		Centre: string,
		CentreTo: string,
		From: string,
		To: string,
		Start: string,
		Finish: string,
	},
}

return {}
