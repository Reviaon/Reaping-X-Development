export type Kind = {
	Size: number,
	Sheets: number,
	Spread: number,
	Life: number,
}

export type Look = { [string]: string }

export type Layer = {
	Color: Color3,
	Transparency: number,
	LightInfluence: number,
	Brightness: number,
	Order: number,
}

export type Config = {
	Kinds: { [string]: Kind },
	Looks: { Middle: Look, Fan: Look },
	Layers: { [string]: Layer },
	Columns: number,
	Frames: number,
	Tile: number,
	Rush: number,
	Middle: number,
	Vary: NumberRange,
	LifeVary: number,
	Foot: NumberRange,
	Side: number,
	Turn: number,
	Tilt: number,
	Most: number,
	Range: number,
	Thickness: number,
	Folder: string,
	Warm: string,
}

export type Throw = {
	Look: Look,
	Flip: boolean,
	At: Vector3,
	Size: number,
	Foot: number,
	Life: number,
}

export type Sheet = {
	Part: Part,
	Images: { [string]: ImageLabel },
	Thrown: Throw,
	Age: number,
	Frame: number,
}

return {}
