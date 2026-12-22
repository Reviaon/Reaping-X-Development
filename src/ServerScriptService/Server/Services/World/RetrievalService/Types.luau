export type Footprint = { Radius: number, Clearance: number }

export type Sky = {
	Shaft: number,
	Height: number,
	Under: { Footprint },
	Hover: number,
	MaxCable: number,
	Pass: { string },
	SeeThrough: number,
	Hops: number,
	Ignore: { { string } },
}

export type Shell = {
	In: { Rise: number, Least: number, Most: number },
	Runway: number,
	Spread: number,
	Middle: number,
	Rise: number,
	Least: number,
	Most: number,
	Beyond: number,
}

export type Route = {
	Shell: Shell,
	Approach: number,
	Cruise: number,
	Speed: number,
	Longest: number,
	Ease: number,
	Settle: number,
	Open: number,
	LowerSpeed: number,
	Grab: number,
	RaiseSpeed: number,
	LongestHaul: number,
	Shut: number,
	Stow: number,
	Leave: number,
	Climb: number,
}

export type RunInSettings = {
	Hook: NumberRange,
	Radius: NumberRange,
	Weave: NumberRange,
	Tries: { number },
	Spacing: number,
	Footprint: Vector3,
	Look: number,
	Clear: number,
	Rim: number,
	Dive: number,
	Climb: number,
	Steepest: { number },
	Sink: number,
	Margin: number,
	Outside: number,
	Close: number,
	Stray: number,
	Plain: number,
}

export type RunIn = { Path: { Vector3 }, Floors: { number } }

export type Turret = {
	Range: number,
	Memory: number,
	Warn: number,
	Interval: number,
	Damage: number,
	Spread: { From: number, To: number, Over: number },
	Lead: number,
	Girth: number,
	Dive: number,
	Ignore: { string },
}

export type Round = {
	Number: number,
	Shot: any,
	Target: Model,
	At: number,
	Stop: number,
}

export type Fight = {
	Angered: { [Model]: number },
	Target: Model?,
	Opened: number,
	NextAt: number,
}

export type Config = {
	Turret: Turret,
	Delay: number,
	Sky: Sky,
	Route: Route,
	RunIn: RunInSettings,
	Flat: number,
	Grace: number,
}

return {}
