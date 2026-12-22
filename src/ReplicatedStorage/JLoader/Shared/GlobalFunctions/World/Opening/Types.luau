export type Times = {
	Close: number,
	Seal: number,
	Rise: number,
}

export type Plan = Times & {
	Start: number,
}

export type Rest = {
	DoorFrom: CFrame,
	DoorTo: CFrame,
	PlatformFrom: CFrame,
	PlatformTo: CFrame,
	PistonFrom: CFrame,
	PistonSize: Vector3,
	Stand: CFrame,
}

export type Config = {
	Room: string,
	Tag: string,
	Status: string,
	Paths: {
		Door: { string },
		DoorEnd: { string },
		Piston: { string },
		Platform: { string },
		PlatformEnd: { string },
		Example: { string },
	},
	Times: Times,
	Ease: number,
	Attributes: {
		Start: string,
		Rider: string,
		Times: { [string]: string },
		Rest: { [string]: string },
	},
	Rim: number,
	Face: number,
	Settle: number,
}

return {}
