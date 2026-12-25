export type Catch = {
	Jumped: string,
	Ran: string,
	Height: number,
	Most: number,
	Airtime: number,
	MaxWatch: number,
}

export type Room = {
	Look: number,
	Step: number,
	Drop: number,
	Rise: number,
	Margin: number,
	Brake: number,
	Ignore: { string },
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
	Room: Room,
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
