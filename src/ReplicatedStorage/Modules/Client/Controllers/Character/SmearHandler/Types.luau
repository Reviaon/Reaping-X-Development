export type Move = {
	Floor: number?,
	Slash: number?,
	Most: number?,
	Leap: { number }?,
	Calm: boolean?,
	Limbs: { string }?,
	Under: { string }?,
}

export type Group = { On: boolean, Clips: { [string]: Move } }

export type Swing = {
	From: number,
	Peak: number,
	Swept: number,
	Way: Vector3,
	Drawn: number?,
}

export type Teeth = {
	Clock: number,
	Way: Vector3,
	Swing: Swing?,
	Lengths: { number },
	Shades: { number },
}

export type Cell = Color3 | false

export type Limb = {
	Name: string,
	Part: BasePart,
	Motor: Motor6D,
	Half: Vector3,
	Cells: { Cell },
	Skin: Color3,
	Worn: BasePart?,
	Covers: { BasePart },
	Hidden: { [BasePart]: boolean },
	Speed: number,
	Swing: Swing?,
	Teeth: Teeth?,
	Until: number?,
	Shown: boolean,
}

export type Rig = {
	Root: BasePart,
	Waist: Motor6D,
	Limbs: { Limb },
}

export type Pose = {
	Clock: number,
	Root: CFrame,
	Waist: CFrame,
	Limbs: { CFrame },
}

export type Patch = {
	Vertices: { number },
	NormalIds: { number },
	ColorIds: { number },
	Positions: { Vector3 },
	Normals: { Vector3 },
	Colors: { Color3 },
	Moved: boolean,
}

export type Sheet = {
	Part: MeshPart,
	Mesh: EditableMesh,
	Patches: { Patch },
	Owner: Model?,
}

export type Playing = {
	Track: AnimationTrack,
	Leaps: number,
	Move: Move,
}

export type Runner = {
	Character: Model,
	Animator: Animator,
	Rig: Rig?,
	Tracks: { Playing },
	Poses: { Pose },
	Sheet: Sheet?,
	Clock: number,
}

export type Arc = { Out: number, From: number, To: number, Thick: number, Wide: number }

export type Config = {
	Animations: { string },
	Live: { string },
	Parent: { string },
	Clothing: string,
	Step: string,
	Priority: number,

	Pool: number,
	Range: number,
	Bounds: Vector3,

	Torso: string,
	Limbs: { string },

	Floor: number,
	Settle: number,
	Skin: number,
	Look: number,
	History: number,
	Still: number,
	MinWeight: number,
	Hidden: number,

	Mesh: { Rows: number, Patches: number, Stations: number },

	Teeth: {
		Long: number,
		Full: number,
		Least: number,
		Uneven: NumberRange,
		Lean: number,
		Sunk: number,
		Point: number,
		Every: number,
		Shade: NumberRange,
		SideOn: number,
	},

	Slash: {
		Speed: number,
		Hold: number,
		Rest: number,
		Least: number,
		Most: number,
		Past: number,
		Join: number,
		Samples: number,
		Half: NumberRange,
		Old: number,
		Shift: NumberRange,
		Ragged: NumberRange,
		Fill: NumberRange,
		Wide: NumberRange,
		Gap: number,
		Shade: NumberRange,
		Arcs: { Arc },
	},

	Color: { Material: Enum.Material, Attribute: string },

	Moves: { [string]: Group },
}

return {}
