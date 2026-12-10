export type Mode = "Surface" | "Diving"

export type Band = number | { Angle: number, Width: number? }

export type DiveLeap = {
	Ahead: number,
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
}

export type Flight = {
	Track: AnimationTrack,
	Began: number,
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
	DiveLook: number,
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
	DiveSplashEffect: string,
	DiveSplashSpeed: number,
	DiveSplashMax: number,

	MoveKeys: { Forward: Enum.KeyCode, Backward: Enum.KeyCode, Left: Enum.KeyCode, Right: Enum.KeyCode },
	DiveKey: Enum.KeyCode,
	BoostKey: Enum.KeyCode,
	LeapKey: Enum.KeyCode,
	LeapSpeed: number,
	LeapGrace: number,
	DiveLeap: DiveLeap,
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
