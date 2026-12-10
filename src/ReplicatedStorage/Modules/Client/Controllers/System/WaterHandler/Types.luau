export type Foam = {
	Reach: number,
	Slack: number,
	Least: number,
	Scan: number,
	Builds: number,
	Rays: number,
	Retry: number,
	MaxObjects: number,
	MaxBeams: number,
	MaxFound: number,
	Relay: number,
	MinSurface: number,
	Level: number,
	MinSpan: number,
	MaxSpan: number,
	Hidden: number,
	Solid: boolean,
	Depth: number,
	Probe: number,
	SegmentLength: number,
	MinSegments: number,
	MaxSegments: number,
	MaxGap: number,
	EdgeLength: number,
	MergeLength: number,
	Width: number,
	Inset: number,
	Lift: number,
	Tilt: number,
	Front: number,
	Cover: number,
	Color: Color3,
	Transparency: number,
	LightInfluence: number,
	Swell: number,
	Period: number,
	Wave: number,
	Rate: number,
	SwellReach: number,
}

export type Config = {
	Tag: string,
	Folder: { string },
	Layers: { [string]: { number } },
	Default: { number },
	Wobble: number,
	WobbleSpeed: number,
	Foam: Foam,
}

export type Layer = {
	U: number,
	V: number,
	TileU: number,
	TileV: number,
	SpeedU: number,
	SpeedV: number,
	Seed: number,
}

export type Surface = {
	Part: BasePart,
	Origin: Vector3,
	Normal: Vector3,
	Half: Vector3,
	Flat: Vector3,
	Round: boolean,
	Host: BasePart?,
}

export type Refusal = {
	At: Vector3,
	Time: number,
}

export type Node = {
	Ok: boolean,
	Arc: number,
	At: Vector3?,
	Out: Vector3?,
	Width: number?,
	Straight: boolean?,
}

export type Piece = {
	Beam: Beam,
	From: number,
	To: number,
}

export type Ring = {
	Key: BasePart,
	Surface: Surface,
	Box: { any },
	Partial: boolean,
	From: Vector3,
	Attachments: { Attachment },
	Beams: { Piece },
	Widths: { number },
	Phases: { number },
	Phase: number,
}

return {}
