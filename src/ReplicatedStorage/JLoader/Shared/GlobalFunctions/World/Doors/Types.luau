export type HingeSide = {
	Toward: string?,
	Away: string?,
}

export type Handle = {
	Along: number,
	Up: number,
}

export type Kind = {
	Label: string?,
	Model: string,
	Has: { string },
	Hinge: HingeSide,
	Handle: Handle,
	Angle: number,
	Seconds: number,
}

export type Plan = {
	Hinge: CFrame,
	From: number,
	To: number,
	Start: number,
	Seconds: number,
}

export type Config = {
	Tag: string,
	Attributes: {
		Hinge: string,
		From: string,
		To: string,
		Start: string,
		Seconds: string,
		Shut: string,
		Handle: string,
	},
	Prompt: string,
	Shove: number,
	Settle: number,
}

return {}
