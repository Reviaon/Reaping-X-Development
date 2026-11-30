export type Profile = {
	Speed: number,
	Damper: number,
	Bounce: number,
	Rock: Vector3,
	Scatter: number,
	Inertia: number,
	MaxMove: number,
	MaxTurn: number,
}

export type Spring = {
	Position: Vector3,
	Velocity: Vector3,
	Speed: number,
	Damper: number,
	Impulse: (Spring, Vector3) -> (),
}

export type Piece = {
	Joint: Motor6D,
	Profile: Profile,
	Move: Spring,
	Turn: Spring,
	Resting: boolean,
}

export type Config = {
	Slow: number,
	Fast: number,
	SlowStrength: number,
	Variance: number,
	LeftLeg: string,
	MinChange: number,
	MaxChange: number,
	StillMove: number,
	StillTurn: number,
	Profiles: { [string]: Profile },
}

return {}
