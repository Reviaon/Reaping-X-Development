export type Button = Enum.UserInputType

export type Begin = () -> ()

export type Style = {
	Ready: (controller: any, state: any) -> boolean,
	Start: (state: any) -> string,
	Press: (controller: any, state: any, button: Button, begin: Begin) -> boolean,
	Release: (controller: any, state: any, button: Button) -> boolean,
	Poll: ((controller: any, state: any, begin: Begin) -> ())?,
	Step: (controller: any, state: any) -> (),
	Loosed: (controller: any, state: any) -> (),
	Next: (controller: any, state: any) -> string?,
	Stopped: (state: any) -> (),
}

export type Direction = "Forward" | "Backward" | "Left" | "Right"

export type Stance = {
	status: string,
	animations: { [string]: string }?,
	moving: { [string]: string | { [string]: string } }?,
	under: { string }?,
	speeds: { [string]: number }?,
	aim_line: string?,
}

export type Curve = {
	Service: any,
	Shot: any,
	Ray: Ray,
	Muzzle: Vector3,
	View: CFrame,
	Slope: number,
}

export type CursorStyle = {
	Sight: string,
	FollowHits: boolean?,
}

export type SightConfig = {
	Styles: { [string]: CursorStyle },
	Steady: { [string]: boolean },
}

export type SightView = {
	Sight: string,
	Phase: string,
	Progress: number,
	Nocked: boolean,
	Arrows: number?,
	Capacity: number?,
	Steady: boolean,
	Drops: { number }?,
}

return {}
