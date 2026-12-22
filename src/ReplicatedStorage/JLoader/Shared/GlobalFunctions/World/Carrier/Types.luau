export type Rotors = { Out: number, Up: number, Ride: number, Rate: number, Flying: number }

export type Tilt = {
	Cruise: number,
	Speed: number,
	Pitch: number,
	Roll: number,
	Climb: number,
	Max: number,
	Lead: number,
	Smooth: number,
	Sample: number,
	Still: number,
	Turn: number,
}

export type Path = {
	Out: NumberRange,
	Lift: number,
	Vanish: number,
}

export type Approach = {
	Speed: number,
	Emerge: number,
	Gather: number,
	Brake: number,
	Longest: number,
	Nose: number,
	Carry: number,
	Drop: number,
	Late: number,
}

export type Wobble = {
	Flight: number,
	Bumps: number,
	BumpRate: number,
	Arrive: number,
	Steady: number,
	Loaded: number,
	Rate: number,
	Vertical: number,
	Yaw: number,
	Blend: number,
}

export type Hold = {
	Every: NumberRange,
	Push: NumberRange,
	Vertical: number,
	Catch: number,
	Overshoot: number,
	Life: number,
	Blend: number,
	Wing: { Lift: NumberRange, Twist: NumberRange, Other: number, Catch: number, Overshoot: number },
}

export type Box = { At: Vector3, Size: Vector3 }

export type Config = {
	Scale: number,
	Rotors: Rotors,
	Tilt: Tilt,
	Approach: Approach,
	Path: Path,
	Wobble: Wobble,
	Hold: Hold,
	Hull: { Box },
	Span: number,
	Turret: Vector3,
	Round: { Speed: number, Reach: number },
	Wash: { Radius: number, Height: number, Full: number, None: number },
}

export type Strike = { Id: number, Share: number, Position: Vector3, Normal: Vector3, Velocity: Vector3 }

return {}
