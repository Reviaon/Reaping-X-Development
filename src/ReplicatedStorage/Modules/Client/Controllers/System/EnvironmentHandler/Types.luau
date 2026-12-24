local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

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
	Exclude: { string },
	Classes: { [string]: { Power: number, Speed: number, Distance: number, Hold: ("Top" | "Base")? } },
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
	Lull: number,
	Surge: number,
	Rush: number,
	Most: number,
	Bias: number,
	Rate: number,
	Wave: number,
	PushRadius: number,
	PushHeight: number,
	PushLean: number,
	Treads: string,
	TreadReach: number,
	TreadPoints: { number },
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
	Axis: Vector3?,
	Wide: number,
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
	WindSurge: number,
	Sky: Sky,
	Sway: Sway,
	Grass: GrassSettings,
	ZonePoll: number,
	SoundFade: number,
	DuckGroup: string,
	Duck: number,
	Visuals: { string },
	VisualsFolder: { string },
	SwarmFolder: string,
	WildlifeFolder: string,
	WildlifeModels: { string },
	WildlifeSettle: number,
	WildlifeSnap: number,
	VisualLinger: number,
	Properties: { [string]: { string } },
}

export type Volume = {
	Part: BasePart,
	Zone: string,
	Priority: number,
	Size: number,
}

export type FlyRecord = {
	Lights: { { Light: Light, Brightness: number } },
	Emitters: { { Emitter: ParticleEmitter, Rate: number, Brightness: number } },
	Trails: { { Trail: Trail, Enabled: boolean } },
	Transparency: number,
}

export type Fly = {
	Part: BasePart,
	Anchor: Vector3,
	Push: Vector3,
	Seed: number,
	EmitIn: number,
	Glow: number?,
}

export type Bunch = {
	Center: Vector3,
	Alpha: number,
	Leaving: boolean,
	Flies: { Fly },
}

export type Traveller = Fly & {
	At: Vector3,
	Heading: Vector3,
	Speed: number,
	Life: number,
	Age: number,
	Alpha: number,
	CheckIn: number,
}

export type Flock = {
	Name: string,
	Def: any,
	Template: BasePart,
	Folder: Folder,
	Running: boolean,
	Bunches: { Bunch },
	Travellers: { Traveller },
	Records: { [BasePart]: FlyRecord },
	Cache: { BasePart },
	Rng: Random,
}

export type Critter = {
	Id: number,
	Kind: string,
	Def: EnvironmentTypes.Wildlife,
	Model: Model,
	Root: BasePart,
	Body: EnvironmentTypes.Body,
	Parts: { [BasePart]: number },
	Tracks: { [string]: AnimationTrack },
	Playing: string?,
	Speed: number,
	ClipSpeed: number,
	Frenzy: boolean,
	Drift: Vector3,
	Alpha: number,
	Shown: number,
	Leaving: boolean,
}

return {}
