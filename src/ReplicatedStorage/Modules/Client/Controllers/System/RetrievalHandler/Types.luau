local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

export type Names = {
	Rotor: string,
	Door: string,
	Claw: string,
	Jaw: string,
	Cables: string,
	Table: { string },
	Traverse: string,
	Elevation: string,
	Muzzles: { string },
	Nose: string,
	Tail: string,
}

export type Wash = {
	Radius: number,
	Height: number,
	Full: number,
	None: number,
	Strength: number,
	Flicker: number,
	Reach: number,
}

export type Cable = { Swing: number, MaxSwing: number, Pin: number }

export type ClawSettings = { Length: number, Hold: number }

export type TurretSettings = {
	Turn: number,
	Low: number,
	High: number,
	Look: RoundLook,
	Round: RoundSettings,
	Blood: BloodSettings,
	Shake: { Shape: string, Near: number, Far: number },
	Flash: FlashSettings,
	Tail: number,
	Kick: number,
	Heard: string,
}

export type StreakLayer = {
	Texture: string,
	Length: number,
	Head: number,
	Tail: number,
	Color: ColorSequence,
	Transparency: NumberSequence,
	Glow: number,
	Bright: number,
}

export type FlareSettings = { Texture: string, Size: number, Color: Color3, Transparency: number, Glow: number, Bright: number }

export type WakeLayer = {
	Texture: string,
	Every: number?,
	Life: number,
	Width: { From: number, To: number },
	Color: ColorSequence,
	Transparency: number,
	Glow: number,
	Bright: number,
}

export type RoundLook = {
	Streak: { Layers: { StreakLayer }, Flares: { FlareSettings }, Light: { Color: Color3, Brightness: number, Range: number } },
	Wake: { Rise: number, Layers: { WakeLayer } },
	Muzzle: { PuffSettings },
	Impact: { Flash: { Color: Color3, Brightness: number, Range: number, Life: number }, Puffs: { PuffSettings } },
}

export type RoundSettings = {
	Ground: string,
	Heard: { Ground: string, Metal: string, Body: string, Whiz: string },
	Metals: { [Enum.Material]: boolean },
	Whiz: { Within: number, Every: number },
	Doubt: { Within: number, Wait: number },
}

export type BloodSource = { Effect: string, Name: string }

export type SpraySettings = {
	Effect: string,
	Name: string,
	Count: number,
	Spread: number,
	Speed: NumberRange,
	Life: NumberRange,
	Size: NumberSequence,
	Fall: number,
}

export type BloodSettings = {
	Effects: { string },
	Reach: number,
	Clear: number,
	Burst: { Effect: string, Name: string, Count: number, Scale: number },
	Back: SpraySettings,
	Through: SpraySettings,
}

export type PuffSettings = Puffs.PuffSettings
export type Puff = Puffs.Puff

export type FlashSettings = {
	Life: number,
	Color: Color3,
	Brightness: number,
	Range: number,
}

export type Flash = {
	Muzzle: Attachment,
	At: Attachment,
	Light: PointLight,
	Puffs: { Puff },
	Shots: number,
	Heard: Sound?,
}

export type StreakTail = { At: Attachment, Length: number }

export type Streak = { Part: BasePart, Tails: { StreakTail }, Flares: { ParticleEmitter }, Light: PointLight }

export type Wake = { Part: BasePart, To: Attachment, Beams: { Beam }, Path: CFrame, StartedAt: number }

export type Impact = { Part: BasePart, Light: PointLight, Puffs: { Puff } }

export type Flying = {
	Streak: Streak,
	Wake: Wake,
	Into: Instance,
	Path: CFrame,
	Travelled: number,
	From: Vector3,
	To: Vector3,
	Normal: Vector3?,
	Wet: boolean,
	StartedAt: number,
	Passes: number?,
	Doubted: boolean,
}

export type Guns = { Target: Model?, Yaw: number, Pitch: number, Kick: number, Next: number, Flashes: { Flash } }

export type JawSettings = { Fold: number, Open: number, Spread: number, Shut: NumberRange }

export type DownwashWater = {
	Ring: string,
	Every: number,
	RingScale: NumberRange,
	Crest: string,
	Crests: number,
	CrestScale: NumberRange,
	Drift: number,
	Spread: NumberRange,
	Reach: number,
}

export type DownwashSettings = {
	Asset: { string },
	Least: number,
	Check: number,
	Move: number,
	Lift: number,
	Depth: number,
	Tint: number,
	Ignore: { { string } },
	Water: DownwashWater,
}

export type Downwash = {
	Model: Model,
	Emitters: { ParticleEmitter },
	Rates: { number },
	Colors: { ColorSequence },
	Turn: CFrame,
	Point: Vector3?,
	Water: boolean,
	Tint: Color3?,
	CheckedAt: number,
	LookedFrom: Vector3?,
	RippledAt: number,
	On: boolean,
}

export type Config = {
	Model: { string },
	Folder: { string },
	Names: Names,
	Spin: number,
	Doors: number,
	Claw: ClawSettings,
	Jaws: JawSettings,
	Turret: TurretSettings,
	Glance: { Effect: string, Color: Color3, Heard: string },
	Wash: Wash,
	Downwash: DownwashSettings,
	Rumble: { Shape: string, Interval: number, Near: number, Far: number, Rush: number, Speed: number, Jitter: number },
	Airflow: AirflowSettings,
	Cable: Cable,
	Sound: VoiceSettings,
	Breach: BreachSettings,
	Detail: number,
	Slow: number,
}

export type VapourSettings = {
	Tip: Vector3,
	Texture: string,
	Color: Color3,
	Transparency: number,
	Width: number,
	Spread: NumberSequence,
	Life: number,
	From: number,
	Full: number,
	Speed: number,
	Rate: number,
}

export type ExhaustSettings = { Nozzles: { string }, Speed: number, Push: number, Least: number, Layers: { PuffSettings } }

export type AirflowSettings = { Vapour: VapourSettings, Exhaust: ExhaustSettings }

export type Airflow = { Trails: { Trail }, Jets: { Puff }, Shown: number }

export type VoiceLayer = { Sound: Sound, Template: Sound }

export type Voice = { Layers: { VoiceLayer }, Volume: number, Pitch: number }

export type VoiceSettings = {
	Heard: string,
	Fade: number,
	Carries: number,
	Bend: number,
	Strain: { Full: number, Pitch: number, Volume: number },
	Follow: number,
}

export type Joint = { Motor: Motor6D, Side: number }

export type CableRest = { Top: Vector3, Bottom: Vector3, Turn: CFrame, Size: Vector3 }

export type Rig = {
	Model: Model,
	Root: BasePart,
	Rotors: { Joint },
	Doors: { Joint },
	Table: Joint?,
	Traverse: Joint?,
	Elevation: Joint?,
	Muzzles: { Attachment },
	Claw: Model,
	ClawRoot: BasePart,
	Jaws: { Joint },
	Cables: BasePart?,
	CableRest: CableRest?,
	Stow: CFrame,
}

export type Shades = {
	Parts: { BasePart },
	Decals: { Decal },
}

export type Veil = {
	Rig: Shades,
	Body: Shades?,
	Span: number,
	Near: boolean?,
	Clipped: boolean,
}

export type BreachSettings = {
	Soft: number,
	Lead: number,
	Strength: number,
}

export type Lifted = {
	Model: Model,
	Parts: { BasePart },
	From: { CFrame },
	Offset: { CFrame },
}

return {}
