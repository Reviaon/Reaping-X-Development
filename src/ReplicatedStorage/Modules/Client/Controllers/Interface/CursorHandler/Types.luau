export type FlashKind = "Target" | "Surface"

export type CursorSheet = {
	Count: number,
	Columns: number,
	Fps: number?,
	Loop: boolean?,
	Progress: boolean?,
}

export type CursorConfig = {
	Rest: string,
	RestScale: number,
	RestFlash: number,
	TemplatePath: { string },
	Sight: string,
	Contact: string,
	Cell: number,
	Step: string,
	Priority: number,
	Reveal: number,
	RevealJump: number,
	RevealWindow: number,
	ConfirmWindow: number,
	Target: string,
	Surface: string,
	SurfaceFlash: boolean,
	Headshot: { Color: Color3, Hold: number, Fade: number },
	Images: { [string]: string },
	Optional: { [string]: boolean },
	Sheets: { [string]: CursorSheet },
}

export type CursorView = {
	Sheet: string,
	Token: any?,
	Progress: number?,
	OnDone: (() -> ())?,
}

export type CursorLayer = {
	Frame: GuiObject,
	Labels: { ImageLabel },
	Bases: { number },
	Colors: { Color3 },
	Tint: Color3?,
	TintAge: number,
	Size: UDim2,
	Sheet: string?,
	Clock: number,
	Progress: number,
	Point: Vector2?,
	Follow: boolean,
	OnDone: (() -> ())?,
	Done: boolean,
	Revealing: number?,
}

export type CursorPlayer = {
	Gui: ScreenGui,
	Sight: CursorLayer,
	Contact: CursorLayer,
	SavedIcon: boolean?,
}

export type PendingHit = {
	Weapon: string,
	Point: Vector2?,
	At: number,
}

return {}
