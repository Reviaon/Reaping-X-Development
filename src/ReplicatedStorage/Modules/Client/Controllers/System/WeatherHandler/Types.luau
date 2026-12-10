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

export type BodySettings = {
	Range: number,
	Least: number,
	Poll: number,
	Fade: number,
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
