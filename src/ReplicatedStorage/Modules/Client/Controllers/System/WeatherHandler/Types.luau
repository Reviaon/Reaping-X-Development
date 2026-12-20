export type RainSettings = {
	Kit: string,
	Rate: number,
	Least: number,
	Radius: number,
	Reach: number,
	Near: number,
	Lead: number,
	Ceiling: number,
	Depth: number,
	Slots: number,
	Lift: number,
	Solid: boolean,
	Splash: number,
	Ripple: string,
	RippleChance: number,
	RippleScale: NumberRange,
}

export type LightningSettings = {
	Kit: string,
	Ground: string,
	Water: string,
	Charge: string,
	Copies: number,
	LightTime: number,
	Strikes: number,
	Height: number,
	Segments: number,
	Least: number,
	Branches: number,
	BranchLength: number,
	BranchSpread: number,
	BranchThickness: number,
	Lean: number,
	Bow: number,
	Wander: number,
	Jaggedness: number,
	Writhe: number,
	Thickness: number,
	Color: Color3,
	Strike: number,
	Hold: number,
	Pulses: number,
	PulseDepth: number,
	Flicker: number,
	FlickerDepth: number,
	Dissipate: number,
	Spread: number,
	Flash: { { number } },
	FlashTime: number,
	FlashRange: number,
	Shake: string,
	ShakeRange: number,
}

export type SurfChop = {
	Kind: string,
	Rate: number,
	Burst: number,
	Radius: number,
	Spread: number,
	Scale: NumberRange,
	Duration: NumberRange,
	Transparency: number,
	Drift: number,
}

export type SurfSpray = {
	Asset: { string },
	Rate: number,
	Facing: number,
	Range: number,
	Refresh: number,
	Burst: number,
	Turn: number,
	MinLength: number,
	MaxLength: number,
	Offset: number,
	Depth: number,
	Amount: number,
	Pool: number,
	Ripple: string,
	RippleEvery: number,
	RippleScale: NumberRange,
}

export type SurfSlosh = {
	Angle: number,
	Period: number,
	Follow: number,
	Step: number,
}

export type SurfSettings = {
	Cell: number,
	Band: number,
	Range: number,
	Budget: number,
	Least: number,
	Neighbours: { Vector3 },
	Smooth: number,
	Chop: SurfChop,
	Spray: SurfSpray,
	Slosh: SurfSlosh,
}

export type SurfCell = {
	Kind: "Dry" | "Open" | "Solid",
	Surface: number,
}

export type SurfBreak = {
	Position: Vector3,
	Normal: Vector3,
}

export type SurfSegment = {
	Centre: Vector3,
	Tangent: Vector3,
	Normal: Vector3,
	Length: number,
}

export type BodySettings = {
	Range: number,
	Least: number,
	Poll: number,
	Fade: number,
}

export type SwellSettings = {
	Strength: number,
}

export type Config = {
	Kits: { string },
	Folder: { string },
	Shelter: { string },
	Live: { string },
	WaterTag: string,
	Ramp: number,
	Linger: number,
	Rain: RainSettings,
	Lightning: LightningSettings,
	Surf: SurfSettings,
	Swell: SwellSettings,
	Bodies: BodySettings,
}

export type Pool = {
	Points: { Attachment },
	Emitters: { ParticleEmitter },
	Used: number,
}

export type Effect = {
	Start: (settings: { [string]: any }) -> boolean,
	Step: (deltaTime: number, level: number) -> (),
	Idle: () -> boolean,
	Stop: () -> (),
}

export type Running = {
	Effect: Effect,
	Settings: { [string]: any },
	Level: number,
	Wanted: boolean,
}

return {}
