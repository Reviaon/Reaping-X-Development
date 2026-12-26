export type Details = { [string]: any }

export type Drop = {
	Kind: string,
	Item: string,
	Details: Details?,
	Lifetime: number?,
	LodgeTime: number?,
	Kept: boolean?,
}

export type Shot = {
	Id: string,
	Origin: Vector3,
	Direction: Vector3,
	Speed: number,
	Gravity: Vector3,
	Drag: number?,
	MaxRange: number,
	Depth: number?,
	Impale: number?,
	Shooter: Model?,
	FiredAt: number,
	Drop: Drop?,
	Lodged: boolean?,
	Taken: boolean?,
	Consumed: boolean?,
	Pinned: boolean?,
	Rebounds: boolean?,
	Skips: number?,
}

export type Config = {
	Unstickable: { { string } },
	Step: number,
	MaxFlight: number,
	Settle: number,
	LodgeTime: number,
	DeathDelay: number,
	Scatter: number,
	MaxHeight: number,
	Clearance: number,
}

return {}
