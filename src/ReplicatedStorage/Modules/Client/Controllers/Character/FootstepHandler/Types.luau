export type Ground = {
	Position: Vector3,
	Normal: Vector3,
	Material: Enum.Material,
	MaterialVariant: string,
	Color: Color3,
	Paint: Color3,
	Kind: string,
	Surface: string,
	Wet: boolean,
}

export type Foot = {
	Leg: BasePart,
	Armed: boolean,
	Peak: number,
	Settling: boolean,
	Lowest: number,
	PlantedAt: number,
	ArmedAt: number,
}

export type LowSwing = {
	Gap: number,
	Sink: number,
	Drop: number,
	Rise: number,
	When: { string },
}

export type Watch = {
	Character: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Feet: { Foot },
	Own: boolean,
	Stilled: number?,
	Height: number,
	Air: { Top: number, Since: number }?,
	WallAt: number?,
	WallClip: WallClip?,
	WallTaken: boolean?,
	RollBy: number?,
}

export type PebbleSettings = {
	Speed: number,
	Count: NumberRange,
	Size: NumberRange,
	Back: NumberRange,
	Up: NumberRange,
	Spread: number,
	Gravity: number,
	Lifetime: number,
	Shrink: number,
	Lift: number,
	Pool: number,
	PoolGrowth: number,
}

export type MarkSettings = {
	Materials: { [Enum.Material]: boolean },
	Scale: Vector2,
	Color: Color3,
	Transparency: number,
	Hold: number,
	Fade: number,
	Roundness: number,
	Thickness: number,
	Lift: number,
	PixelsPerStud: number,
	Pool: number,
}

export type Textures = {
	Variants: { [string]: Color3 },
	Surface: Color3,
}

export type SurfaceSettings = {
	Attribute: string,
	Fallback: string,
	Materials: { [Enum.Material]: string },
	Variants: { [Enum.Material]: { [string]: string } },
	Names: { { Part: string, Surface: string } },
}

export type StepSounds = {
	Steps: string,
	Lands: string,
	Speed: NumberRange,
	Gain: NumberRange,
	Mute: { string },
	Muted: string,
}

export type LandingSettings = {
	Shared: { [string]: string },
	Drop: NumberRange,
	Gain: NumberRange,
	Least: number,
	Moved: number,
	Barred: { string },
	Rate: number,
	Layers: { Layer },
	Roll: Roll,
}

export type Layer = { Sound: string, At: number?, Rate: number?, Gain: NumberRange }

export type Roll = {
	Clip: string,
	Within: number,
	Early: number,
	Cues: { { At: number, Sound: string, Rate: number?, Gain: number } },
}

export type WallClip = { Speed: number, Lands: number?, Plants: { { Leg: string, At: number } } }

export type WallSettings = {
	Reach: number,
	Clips: { [string]: WallClip },
}

export type Config = {
	Assets: { string },
	Pebble: { string },
	Visuals: { string },
	Kinds: { [string]: string },
	Fallback: string,
	Materials: { [Enum.Material]: string },
	Legs: { string },
	Range: number,
	MinSpeed: number,
	SwimStatus: string,
	Still: { string },
	StillGrace: number,
	Airborne: number,
	Lift: number,
	Contact: number,
	Rise: number,
	Land: number,
	Rest: number,
	Stale: number,
	Swing: LowSwing,
	RayUp: number,
	RayDepth: number,
	Wet: number,
	ColorAttribute: string,
	Surfaces: SurfaceSettings,
	Sounds: StepSounds,
	Landing: LandingSettings,
	Walls: WallSettings,
	PrintPool: number,
	Marks: MarkSettings,
	Pebbles: PebbleSettings,
}

return {}
