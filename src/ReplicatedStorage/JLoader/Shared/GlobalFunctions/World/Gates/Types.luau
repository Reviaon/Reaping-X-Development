export type Settings = {
	Rise: number,
	Seconds: number,
	Fade: number,
}

export type Plan = Settings & {
	From: CFrame,
	Start: number,
}

export type Config = {
	Tag: string,
	Attributes: {
		From: string,
		Start: string,
		Rise: string,
		Seconds: string,
		Fade: string,
		Shown: string,
		Solid: string,
	},
	Settle: number,
}

return {}
