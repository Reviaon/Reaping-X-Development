local Gait = require("../../Gait/Types")

export type Config = {
	Sets: { { Status: string?, Clips: Gait.Set } },
	Fade: number,
	Stop: number,
	Off: { [string]: boolean },
	Square: { [string]: boolean },
}

export type State = {
	track: AnimationTrack?,
	clip: string?,
	direction: Gait.Direction?,
	turn: number,
	trove: any,
}

return {}
