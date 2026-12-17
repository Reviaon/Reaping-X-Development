export type Names = {
	Main: string,
	Tail: string,
	Stretcher: string,
	Canopy: string,
	Sound: string,
}

export type Tilt = { Pitch: number, Roll: number, Max: number, Sample: number, Still: number, Turn: number }

export type Path = {
	In: NumberRange,
	Out: NumberRange,
	Ease: number,
	Settle: number,
	Lift: number,
	Emerge: number,
	Vanish: number,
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

export type Wobble = {
	Flight: number,
	Bumps: number,
	BumpRate: number,
	Arrive: number,
	Steady: number,
	Loaded: number,
	Rate: number,
	Vertical: number,
	Yaw: number,
	Blend: number,
}

export type Hold = {
	Every: NumberRange,
	Push: NumberRange,
	Vertical: number,
	Catch: number,
	Overshoot: number,
	Life: number,
	Blend: number,
}

export type Sway = { Pitch: number, Roll: number, Rate: number }

export type Cable = {
	Width: number,
	Color: Color3,
	Shown: number,
	Swing: number,
	MaxSwing: number,
	Pin: number,
	Rest: number,
}

export type DownwashWater = {
	Ring: string,
	Every: number,
	RingScale: NumberRange,
	Crest: string,
	Crests: number,
	CrestScale: NumberRange,
	Drift: number,
	Spread: NumberRange,
}

export type DownwashSettings = {
	Asset: { string },
	Least: number,
	Check: number,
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
	RippledAt: number,
	On: boolean,
}

export type BodySettings = {
	Load: number,
	Lay: number,
}

export type Config = {
	Model: { string },
	Folder: { string },
	Names: Names,
	Spin: { Main: number, Tail: number },
	Tilt: Tilt,
	Path: Path,
	Wobble: Wobble,
	Hold: Hold,
	Sway: Sway,
	Wash: Wash,
	Downwash: DownwashSettings,
	Rumble: { Shape: string, Interval: number, Near: number, Far: number, Jitter: number },
	Cable: Cable,
	Body: BodySettings,
	Sound: { RollOff: number, Near: number, Fade: number },
	Breach: BreachSettings,
	Detail: number,
	Slow: number,
}

export type Rig = {
	Model: Model,
	Root: BasePart,
	Main: Motor6D?,
	Tail: Motor6D?,
	Stretcher: Model,
	StretcherRoot: BasePart,
	Cable: Beam,
	Sound: Sound?,
	Volume: number,
	Turn: CFrame,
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
