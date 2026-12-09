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
	Bodies: BodySettings,
}

export type Pool = {
	Points: { Attachment },
	Emitters: { { ParticleEmitter } },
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
