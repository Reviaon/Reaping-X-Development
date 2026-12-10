export type Catch = {
	Status: string,
	Height: number,
	Airtime: number,
	MaxWatch: number,
}

export type Config = {
	Animation: string,
	Status: string,
	RotateStatus: string,
	FacingSource: string,
	AlignName: string,
	StepName: string,
	StartAt: number,
	Speed: number,
	Priority: Enum.AnimationPriority,
	Fade: number,
	EndFade: number,
	MinAirtime: number,
	MinSpeed: number,
	ExitSpeed: number,
	MaxTime: number,
	Fallback: number,
	TurnSpeed: number,
	ForcePerMass: number,
	ImpulsePriority: number,
	ArmTime: number,
	Refused: { [string]: boolean },
	Catch: Catch,
}

export type Touchdown = {
	Began: number,
	Heading: Vector3,
	Forced: boolean,
	Apex: number,
	Due: boolean,
}

export type Rolling = {
	Track: AnimationTrack,
	Velocity: LinearVelocity,
	Align: AlignOrientation,
	Direction: Vector3,
	Entry: number,
	Began: number,
	Duration: number,
}

return {}
