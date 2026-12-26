local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

export type Foam = {
	Enabled: boolean,
	Reach: number,
	Slack: number,
	Least: number,
	Scan: number,
	Builds: number,
	Rays: number,
	Retry: number,
	MaxObjects: number,
	MaxBeams: number,
	MaxFound: number,
	Relay: number,
	MinSurface: number,
	Level: number,
	MinSpan: number,
	MaxSpan: number,
	Hidden: number,
	Solid: boolean,
	Depth: number,
	Probe: number,
	SegmentLength: number,
	MinSegments: number,
	MaxSegments: number,
	MaxGap: number,
	EdgeLength: number,
	MergeLength: number,
	Width: number,
	Inset: number,
	Lift: number,
	Tilt: number,
	Front: number,
	Cover: number,
	Color: Color3,
	Transparency: number,
	LightInfluence: number,
	Swell: number,
	Period: number,
	Wave: number,
	Rate: number,
	SwellReach: number,
}

export type WadeSettings = {
	Effect: { string },
	Timeout: number,
	Reach: number,
	Interval: number,
	FadeIn: number,
	FadeOut: number,
	Pitch: NumberRange,
	Spray: boolean,
	Crest: string,
	CrestSpeed: number,
	Steps: string,
}

export type Particles = {
	Rate: number,
	Prewarm: number,
	Lifetime: NumberRange,
	Size: { { number } },
	Color: Color3,
	Transparency: { { number } },
	LightEmission: number?,
	Speed: NumberRange,
	Spread: number?,
	Acceleration: Vector3,
	Drag: number,
}

export type FieldSettings = {
	Box: Vector3,
	Forward: number,
	Texture: string,
	Motes: Particles,
	Risers: Particles,
	DetailShare: number,
	BlurName: string,
	BlurDown: number,
	BlurUp: number,
	FadeDepth: number,
	IntensityRate: number,
	PitchRate: number,
}

export type LimbSpec = {
	Scale: number,
	Rate: number,
	Splash: boolean,
}

export type LimbSettings = {
	Wake: { string },
	Splash: { string },
	Ripple: string,
	Parts: { [string]: LimbSpec },
	Reach: number,
	Least: number,
	Scan: number,
	MaxSwimmers: number,
	Slack: number,
	MinDepth: number,
	MaxDepth: number,
	Lift: number,
	MinSpeed: number,
	FullSpeed: number,
	SplashSpeed: number,
	SplashFull: number,
	SplashGap: number,
	SplashScale: number,
	SplashBurst: number,
	RippleScale: number,
	RippleLeast: number,
	SplashVolume: number,
	SplashPitch: NumberRange,
	SoundGap: number,
	Linger: number,
}

export type LimbEmitter = {
	Emitter: ParticleEmitter,
	Rate: number,
	Burst: number,
}

export type Limb = {
	Part: BasePart,
	Spec: LimbSpec,
	Attachment: Attachment,
	Emitters: { LimbEmitter },
	Last: Vector3?,
	Hand: Vector3?,
	Ready: number,
	Lit: boolean,
}

export type LimbSwimmer = {
	Character: Model,
	Root: BasePart,
	Limbs: { Limb },
	Splash: Attachment,
	Bursts: { LimbEmitter },
	Sound: Sound?,
	Surface: number,
	Wanted: boolean,
	Quiet: number,
	Splashed: boolean,
}

export type SiltSettings = {
	Reach: number,
	Least: number,
	Scan: number,
	Under: number,
	Near: NumberRange,
	Speed: NumberRange,
	Slow: number,
	Weakest: number,
	Jumped: number,
	Every: number,
	Loose: { [Enum.Material]: boolean },
	Patch: Vector3,
	Over: number,
	Behind: number,
	Stray: number,
	Lean: number,
	Pale: number,
	Puffs: { Puffs.PuffSettings },
}

export type SiltBody = {
	Last: Vector3,
	Gone: number,
}

export type UnderwaterSettings = {
	Key: string,
	Overlay: string,
	Depth: number,
	Field: FieldSettings,
}

export type StylizedSettings = {
	Enabled: boolean,
	Tag: string,
}

export type Config = {
	Tag: string,
	ScrollTag: string,
	Folder: { string },
	Layers: { [string]: { number } },
	Default: { number },
	Wobble: number,
	WobbleSpeed: number,
	Stylized: StylizedSettings,
	Wade: WadeSettings,
	Limbs: LimbSettings,
	Silt: SiltSettings,
	Underwater: UnderwaterSettings,
	Foam: Foam,
}

export type WearSound = {
	Sound: Sound,
	Volume: number,
	Speed: number,
	Tween: Tween?,
}

export type Wear = {
	Root: BasePart,
	Attachment: Attachment,
	Rest: Vector3,
	Emitters: { ParticleEmitter },
	Sounds: { WearSound },
	Active: boolean,
}

export type Layer = {
	U: number,
	V: number,
	TileU: number,
	TileV: number,
	SpeedU: number,
	SpeedV: number,
	Seed: number,
}

export type Surface = {
	Part: BasePart,
	Origin: Vector3,
	Normal: Vector3,
	Half: Vector3,
	Flat: Vector3,
	Round: boolean,
	Host: BasePart?,
}

export type Refusal = {
	At: Vector3,
	Time: number,
}

export type Node = {
	Ok: boolean,
	Arc: number,
	At: Vector3?,
	Out: Vector3?,
	Width: number?,
	Straight: boolean?,
}

export type Piece = {
	Beam: Beam,
	From: number,
	To: number,
}

export type Ring = {
	Key: BasePart,
	Surface: Surface,
	Box: { any },
	Partial: boolean,
	From: Vector3,
	Attachments: { Attachment },
	Beams: { Piece },
	Widths: { number },
	Phases: { number },
	Edges: { Vector3 },
	Across: { Vector3 },
	Live: { number },
	Phase: number,
}

return {}
