export type Ripple = {
	Kind: string,
	Scale: number,
}

export type Splash = {
	Size: number,
	Volume: number,
	Pitch: number,
	DropletScale: number,
	Carry: number,
}

export type Sink = {
	Probe: number,
	Keep: number,
	Drag: number,
	SinkSpeed: number,
	Turn: number,
	FadeDelay: number,
	FadeTime: number,
	Ripple: Ripple,
	Splash: Splash,
}

export type Bodies = {
	Folder: string,
	Skin: number,
	Radius: number,
}

export type Config = {
	Defaults: { Speed: number, Gravity: number, Range: number },
	Stick: { Time: number, Depth: number },
	Landed: { Tag: string, Shot: string },
	PoolSize: number,
	Tip: string,
	TipRotation: CFrame,
	PassThrough: { [string]: boolean },
	MaxPasses: number,
	Bodies: Bodies,
	Water: Sink,
	Dodge: { From: string, Until: string },
	Debug: { Lifetime: number, Color: Color3, HitColor: Color3 },
}

export type Entry = {
	Position: Vector3,
	Normal: Vector3,
	Instance: BasePart?,
	Distance: number,
}

return {}
