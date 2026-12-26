local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

export type TrailLayer = {
	Texture: string?,
	Width: number,
	Life: number,
	Color: ColorSequence,
	Transparency: NumberSequence,
	Shape: NumberSequence,
	Glow: number,
	Lit: number,
}

export type Trail = {
	At: number,
	Layers: { TrailLayer },
}

export type Sway = { Angle: number, Rate: number, Settle: number }

export type Motion = {
	Balance: number,
	Spin: number,
	Tumble: number,
	Sway: Sway,
}

export type Whiz = {
	Path: string,
	Within: number,
	Pitch: NumberRange,
	Gain: number,
}

export type ImpactLook = {
	Sound: string,
	Pitch: NumberRange,
	Gain: number,
	Quiet: number,
	Full: number,
	Scale: number,
}

export type Look = {
	Trail: Trail,
	Motion: Motion,
	Quiver: Sway,
	Whiz: Whiz,
	Impact: ImpactLook,
}

export type Chips = {
	Count: NumberRange,
	Least: Vector3,
	Most: Vector3,
	Speed: NumberRange,
	Spread: number,
	Life: NumberRange,
	Shade: number,
	Fall: number?,
	Drag: number?,
	Color: Color3?,
	Material: Enum.Material?,
}

export type Surface = {
	Materials: { Enum.Material },
	Variants: { string }?,
	Names: { string }?,
	Sound: string,
	Heard: string?,
	Depth: number,
	Quiver: number,
	Skip: number?,
	Chips: { Chips }?,
	Puffs: { Puffs.PuffSettings },
}

return {}
