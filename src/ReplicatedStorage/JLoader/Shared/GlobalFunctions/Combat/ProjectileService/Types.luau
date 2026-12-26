export type Ripple = {
	Kind: string,
	Scale: number,
}

export type Splash = {
	Size: number,
	Volume: number,
	Pitch: number,
	Kind: string,
}

export type Sink = {
	Probe: number,
	Keep: number,
	Drag: number,
	Rise: number,
	Float: number,
	MaxTime: number,
	Turn: number,
	FadeDelay: number,
	FadeTime: number,
	Ripple: Ripple,
	Splash: Splash,
}

export type Bodies = {
	Folder: string,
	Skin: number,
	Radius: number,
}

export type Bounce = {
	Bounce: number,
	Slide: number,
	Stray: number,
	Least: number,
	Inset: number,
	Life: number,
	Most: number,
}

export type Skip = Bounce & { Speed: number, Heavier: number }

export type Rebound = Bounce & {
	Heavier: number,
	Rest: number,
	Floor: number,
	Recoil: { Share: number, Least: number, Most: number, Up: number },
	Sink: number,
	Bed: number,
}

export type Sway = { Angle: number, Rate: number, Settle: number }

export type Body = { Tip: CFrame, Rest: CFrame, Length: number }

export type Motion = {
	Body: Body,
	Pivot: number,
	Spin: number,
	Roll: number,
	Turns: number,
	Over: number,
	Eased: boolean,
	Sway: Sway?,
	Across: number,
}

export type Whiz = {
	Every: number,
	Far: number,
	Apart: number,
	Fresh: number,
	Peak: number,
	Takes: { [number]: { Peak: number, Gain: number } },
}

export type Strike = { Id: number, Share: number, Position: Vector3, Normal: Vector3, Velocity: Vector3 }

export type Config = {
	Defaults: { Speed: number, Gravity: number, Range: number, Drag: number },
	Stick: { Time: number, Depth: number },
	Landed: { Tag: string, Shot: string },
	PoolSize: number,
	Tip: string,
	TipRotation: CFrame,
	PassThrough: { [string]: boolean },
	MaxPasses: number,
	Bodies: Bodies,
	Water: Sink,
	Glance: Bounce,
	Skip: Skip,
	Rebound: Rebound,
	Tumble: { Turns: number, Time: number },
	Chips: { Most: number, Fall: number, Drag: number, Reach: number, Shrink: number },
	Impact: { Full: number, Least: number, Range: number, Lift: number },
	Burn: { Back: number, Step: number, Settle: number, Lodge: number, Sound: string },
	Whiz: Whiz,
	Dodge: { From: string, Until: string },
	Debug: { Lifetime: number, Color: Color3, HitColor: Color3 },
}

export type Entry = {
	Position: Vector3,
	Normal: Vector3,
	Instance: BasePart?,
	Distance: number,
}

return {}
