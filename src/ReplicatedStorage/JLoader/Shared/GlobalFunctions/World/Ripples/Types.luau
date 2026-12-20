export type Kind = {
	Image: string,
	Size: number,
	Duration: number,
	Directional: boolean,
	Follow: number,
	Start: number,
}

export type Config = {
	Kinds: { [string]: Kind },
	Columns: number,
	Frames: number,
	Tile: number,
	MaxVisible: number,
	Lift: number,
	WaterBrightness: number,
	Thickness: number,
	Range: number,
	Folder: string,
	Fallback: Vector3,
}

export type Options = {
	Size: number?,
	Scale: number?,
	Duration: number?,
	Color: Color3?,
	Transparency: number?,
	Anchor: BasePart?,
	Follow: number?,
	Attach: boolean?,
	Drift: Vector3?,
}

export type Tile = {
	Part: Part,
	Gui: SurfaceGui,
	Image: ImageLabel,
	Frame: number,
	Age: number,
	Duration: number,
	Origin: CFrame,
	Anchor: BasePart?,
	AnchorFrom: Vector3,
	Follow: number,
	Drift: Vector3,
	Since: number,
	Local: CFrame?,
	Water: boolean,
	Revision: number,
}

return {}
