local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")
local Footing = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Footing")

export type Joint = {
	Bone: Bone,
	Turn: number,
	Look: number,
	Low: number,
	Written: CFrame?,
	Base: CFrame?,
}

export type Body = {
	Model: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Animator: Animator?,
	Bend: MobTypes.Bend,
	Joints: { Joint },
	Yaw: number?,
	Rate: number,
	Curve: number,
	Look: number,
	Tilt: number,
	Low: number,
	Weight: number,
	Busy: boolean,
	Held: boolean,
	Neck: Bone?,
	Dodge: number?,
	Rise: number,
	DodgeAt: number,
	DodgeUntil: number,
	DodgeSide: number,
	WatchAt: number,
	Posed: boolean,
}

export type Slope = {
	Model: Model,
	Root: BasePart,
	Joints: { Motor6D },
	Stand: Vector3,
	Height: number,
	Reading: Footing.Reading,
	From: CFrame?,
	Velocity: Vector3,
	Last: Vector3?,
	Pitch: number,
	Roll: number,
	Lift: number,
	ReadAt: number,
	Held: boolean,
	Level: boolean,
}

export type Growl = {
	Model: Model,
	Path: string,
	Sound: Sound?,
	NextAt: number,
}

export type Eyes = {
	Part: BasePart,
	Bone: Bone,
	Root: BasePart,
	Rest: CFrame,
	Humanoid: Humanoid,
	Shine: Color3,
	Skin: SurfaceAppearance?,
	Material: Enum.Material,
	Color: Color3,
	Level: number,
	Lit: boolean,
}

return {}
