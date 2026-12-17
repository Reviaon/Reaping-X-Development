export type Sky = {
	Shaft: number,
	Height: number,
	Rotor: number,
	Clearance: number,
	Hover: number,
	MaxCable: number,
	Pass: { string },
	SeeThrough: number,
	Hops: number,
	Ignore: { { string } },
}

export type Shell = {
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
	LowerSpeed: number,
	Grab: number,
	RaiseSpeed: number,
	Stow: number,
	Leave: number,
	Climb: number,
}

export type Config = {
	Delay: number,
	Sky: Sky,
	Route: Route,
	Grace: number,
}

return {}
