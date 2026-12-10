export type Wind = {
	Speed: number,
	Power: number,
	Direction: Vector3,
	Gust: number,
	Sway: number,
}

export type Sky = {
	Cover: number,
	Density: number,
	Color: Color3,
	Wind: Wind,
}

export type Sway = {
	Speed: number,
	Turn: number,
	Least: number,
	Classes: { [string]: { Power: number, Speed: number, Distance: number } },
}

export type GrassSettings = {
	Tag: string,
	Reach: number,
	Least: number,
	Cell: number,
	Fade: number,
	Step: number,
	Shadows: boolean,
	CalmPower: number,
	CalmSpeed: number,
	Lean: number,
	Bias: number,
	Rate: number,
	Wave: number,
	PushRadius: number,
	PushHeight: number,
	PushLean: number,
	Give: number,
	Return: number,
	Flat: number,
	Dark: number,
	FlatFall: number,
	FlatHold: number,
	FlatRise: number,
	FlatStep: number,
	Rustle: Rustle,
}

export type Rustle = {
	Sound: string,
	MinSpeed: number,
	Stride: number,
	Gap: number,
	Brush: number,
	FullSpeed: number,
	Least: number,
	Reach: number,
}

export type Walker = {
	Character: Model,
	Root: BasePart,
	Feet: Vector3,
	Speed: number,
	Grounded: boolean,
	Local: boolean,
}

export type Blade = {
	Part: BasePart,
	Rest: CFrame,
	Base: Vector3,
	Local: CFrame,
	Phase: number,
	Bend: number,
	Key: Vector3,
	PushX: number,
	PushZ: number,
	ShownX: number,
	ShownZ: number,
	Size: Vector3,
	Turn: CFrame,
	Look: SurfaceAppearance?,
	Tint: Color3,
	Squash: number,
	Since: number,
	Watching: RBXScriptConnection?,
}

export type Config = {
	Presets: { string },
	Fade: TweenInfo,
	ClockOwned: { [string]: boolean },
	SkyFade: TweenInfo,
	WindStep: number,
	WindPeriod: number,
	WindWrap: number,
	WindSeed: number,
	Sky: Sky,
	Sway: Sway,
	Grass: GrassSettings,
	ZonePoll: number,
	SoundFade: number,
	DuckGroup: string,
	Duck: number,
	Visuals: { string },
	VisualsFolder: { string },
	VisualLinger: number,
	Properties: { [string]: { string } },
}

export type Volume = {
	Part: BasePart,
	Zone: string,
	Priority: number,
	Size: number,
}

return {}
