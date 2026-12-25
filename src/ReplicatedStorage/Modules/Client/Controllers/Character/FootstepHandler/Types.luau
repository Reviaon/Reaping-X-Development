export type Ground = {
	Position: Vector3,
	Normal: Vector3,
	Material: Enum.Material,
	MaterialVariant: string,
	Color: Color3,
	Paint: Color3,
	Kind: string,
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

export type StepSounds = {
	Kinds: { [string]: string },
	RunSpeed: number,
	Mute: { string },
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
	Sounds: StepSounds,
	PrintPool: number,
	Marks: MarkSettings,
	Pebbles: PebbleSettings,
}

return {}
