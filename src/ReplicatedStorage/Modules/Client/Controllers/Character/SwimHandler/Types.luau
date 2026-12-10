export type Mode = "Surface" | "Diving"

export type Band = number | { Angle: number, Width: number? }

export type Under = {
	Duration: number,
	DipSpeed: number,
	Brake: number,
	ClipEnd: number,
	MaxTime: number,
	EntrySink: number,
}

export type Roll = {
	Role: string,
	Status: string,
	RotateStatus: string,
	FacingSource: string,
	AlignName: string,
	TurnSpeed: number,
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
	ForcePerMass: number,
	ImpulsePriority: number,
}

export type Touchdown = {
	Began: number,
	Heading: Vector3,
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

export type Dolphin = {
	Began: number,
	Direction: Vector3,
}

export type DiveLeap = {
	Under: Under,
	Roll: Roll,
	Speed: number,
	Rise: number,
	Roles: { string },
	StartAt: number,
	EntryAt: number,
	Priority: Enum.AnimationPriority,
	Fade: number,
	EndFade: number,
	MaxAirtime: number,
	MaxTilt: number,
	BackTilt: number,
	TiltFrequency: number,
	Recheck: number,
	Ripple: { Kind: string, Scale: number },
}

export type Exit = {
	Ripple: string,
	Scale: number,
	LeapScale: number,
	Droplets: number,
	Carry: number,
	Volume: number,
}

export type Entry = {
	Depth: number,
	Brake: number,
	Settle: number,
	Rest: number,
}

export type Arc = {
	Step: number,
	FeetDrop: number,
}

export type LandingKind = "Water" | "Shallow" | "Ground"

export type Landing = {
	Kind: LandingKind,
	Time: number,
	Point: Vector3,
	Sinking: number?,
}

export type Flight = {
	Track: AnimationTrack,
	Began: number,
	Checked: number,
}

export type Config = {
	Status: string,
	ModeAttribute: string,
	RotateStatus: string,
	SprintStatus: string,
	RefusedBy: { [string]: boolean },
	JointOwnerAttribute: string,

	EnterDepth: number,
	ExitDepth: number,
	ExitGrace: number,
	StandColumn: number,
	StandMargin: number,
	StandReach: number,
	GroundReach: number,
	HeadHeight: number,
	SinkLook: number,
	Slack: number,

	ObstacleReach: number,
	WallNormal: number,
	ObstacleShape: Vector3,

	TransitionFallback: number,
	HoldBreak: { [string]: number },
	DiveRoom: number,
	PlungeSpeed: number,
	PlungeMax: number,
	DiveLead: number,
	DiveGrace: number,

	FloorClearance: number,
	FloorBrake: number,
	FloorLook: number,

	SurfaceSpeed: number,
	SurfaceSprint: number,
	DivingSpeed: number,
	DivingSprint: number,

	BoostSpeed: number,
	BoostAhead: number,
	BoostFrame: number,
	BoostCooldown: number,
	BoostFieldOfView: number,
	BoostLensTime: number,
	BoostLensBack: number,
	BoostLensStyle: Enum.EasingStyle,
	BoostLensDirection: Enum.EasingDirection,

	DiveSpeed: number,
	DiveTime: number,
	Acceleration: number,
	Drag: number,

	FloatDepth: number,
	FloatStroke: number,
	FloatForce: number,
	FloatVelocity: number,
	FloatResponsiveness: number,
	MoveForce: number,
	TurnTorque: number,
	TurnResponsiveness: number,

	Effect: { string },
	WakeParticles: boolean,
	EffectTimeout: number,
	EffectFadeIn: number,
	EffectFadeOut: number,
	BodyEffect: string,
	SplashEffect: string,
	SplashSpeed: number,
	SplashParts: { string },
	SplashGap: number,
	DiveSplashEffect: string,
	DiveSplashSpeed: number,
	DiveSplashMax: number,
	Exit: Exit,

	MoveKeys: { Forward: Enum.KeyCode, Backward: Enum.KeyCode, Left: Enum.KeyCode, Right: Enum.KeyCode },
	DiveKey: Enum.KeyCode,
	BoostKey: Enum.KeyCode,
	LeapKey: Enum.KeyCode,
	LeapSpeed: number,
	LeapGrace: number,
	DiveLeap: DiveLeap,
	Arc: Arc,
	Entry: Entry,
	MoveThreshold: number,

	Animations: { [string]: string },
	DiveRoles: { string },
	StrokeBands: { [string]: Band },
	StrokePhases: { [string]: number },
	ModeStrokes: { [string]: { [string]: string } },
	IdlePriority: Enum.AnimationPriority,
	StrokePriority: Enum.AnimationPriority,
	FadeTime: number,
	StrokeRateMin: number,
	StrokeRateMax: number,

	LeanPitchMax: number,
	SurfacePitchDown: number,
	LeanYawMax: number,
	LeanRollMax: number,
	LeanBankPerRadian: number,
	BoostPitchMax: number,
	BoostYawMax: number,
	BoostRollMax: number,
	BoostBankPerRadian: number,
	TurnSmoothing: number,
	TurnWindow: number,
	RollFrequency: number,
	LeanFrequency: number,
	BoostLeanFrequency: number,
	LeanEngageTime: number,
	LeanReleaseTime: number,
	LeanRollSign: number,
	LeanRollAxis: "Spine" | "Look",

	IdleRate: number,
	IdleFall: number,
}

export type Prelude = {
	Role: string,
	Until: number,
}

export type Worn = {
	Root: BasePart,
	Attachment: Attachment,
	Rest: Vector3,
	Emitters: { ParticleEmitter },
	Sounds: { { Sound: Sound, Volume: number } },
	Active: boolean,
}

return {}
