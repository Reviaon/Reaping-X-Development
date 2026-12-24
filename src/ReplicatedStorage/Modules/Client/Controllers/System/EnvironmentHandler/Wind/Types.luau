export type Air = {
	Eye: Vector3,
	Ear: Vector3,
	Look: Vector3,
	Heading: Vector3,
	Speed: number,
	Power: number,
	Clock: number,
	Front: number,
	Pace: number,
}

export type Route = {
	Points: { Vector3 },
	Marks: { number },
	Length: number,
}

export type Floor = {
	Position: Vector3,
	Hit: RaycastResult,
	Wet: boolean,
}

export type Sheet = {
	Beam: Beam,
	Back: Attachment,
	Front: Attachment,
	Route: Route?,
	Along: number,
	Length: number,
	Width: number,
	Height: number,
	Speed: number,
	Age: number,
	Life: number,
	Shown: number,
	Image: number,
	Left: boolean?,
}

export type Piece = {
	Part: BasePart,
	Decals: { Decal },
}

export type Bit = {
	Piece: Piece,
	Position: Vector3,
	Velocity: Vector3,
	Spin: Vector3,
	Turn: Vector3,
	Floor: number?,
	Wet: boolean,
	Look: number,
	Age: number,
	Life: number,
	Rest: number?,
	Fade: number,
	Seed: number,
	Def: any,
}

export type Shape = {
	Near: number,
	Far: number,
	Side: number,
	Drop: number,
	Tries: number,
	Seen: number,
}

export type SheetSettings = {
	Images: { string },
	Left: { string }?,
	Rate: number,
	Most: number,
	Spots: Shape,
	Speed: number,
	Length: NumberRange,
	Width: NumberRange,
	Height: NumberRange,
	Life: NumberRange,
	Lift: number?,
	Closest: number,
	Ends: number,
	Clearest: number,
	LightInfluence: number,
}

export type Flock = {
	Name: string,
	Settings: SheetSettings,
	Tint: (Floor) -> Color3?,
	Live: { Sheet },
	Idle: { Sheet },
	Host: BasePart?,
	Credit: number,
}

export type Puff = {
	Texture: string,
	Frames: number,
	Rate: number,
	Size: NumberRange,
	Life: NumberRange,
	Clearest: number,
	Swell: number,
}

export type Scuff = {
	Patch: BasePart,
	Emitter: ParticleEmitter,
	Age: number,
	Life: number,
	On: boolean,
}

export type Bed = {
	Sound: string,
	Calm: number,
	Gust: number,
	Pitch: number,
}

export type Config = {
	Least: number,
	Full: number,
	Slowest: number,
	Fastest: number,
	Folder: { string },
	Ground: { string },
	Shelters: number,
	Kept: { Size: number, Ahead: number, Transparency: number },
	Plain: { Near: number, Far: number, Along: number, Across: number },
	Skin: number,
	Open: { Up: number, Tilt: number, Every: number, Ease: number, Slack: number },
	Route: { Step: number, Rise: number, Drop: number, Up: number, Down: number, Climb: number, Fewest: number },
	Gusts: { Color: Color3, Sheet: SheetSettings },
	Dust: {
		Sheet: SheetSettings,
		Pale: number,
		Level: number,
		Attribute: string,
		Unread: Color3,
		Skip: { [Enum.Material]: boolean },
	},
	Dirt: {
		Loose: { [Enum.Material]: boolean },
		Rate: number,
		Most: number,
		Spots: Shape,
		Patch: Vector3,
		Life: NumberRange,
		Height: number,
		Linger: number,
		Dry: Color3,
		Tan: number,
		Lift: number,
		Least: number,
		Puff: Puff,
		Rise: NumberRange,
		Spread: number,
		Drag: number,
		LightInfluence: number,
		Shade: number,
		Shadow: number,
		Grass: number,
	},
	Carried: { Adrift: number, Spots: Shape, Kicked: Shape, Tuft: number, Level: NumberRange, Check: number, Thickness: number },
	Air: { Every: number, Full: number, Indoors: number, Beds: { [string]: Bed } },
}

return {}
