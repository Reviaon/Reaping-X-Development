export type Config = {
	Tag: string,
	RadiusAttribute: string,
	Radius: number,
	Lift: number,
	TouchAttribute: string,
	Touch: { Part: number, Attachment: number },
	Core: { number },
	Status: string,
	Parts: string,
	Seared: string,
	Lit: string,
	Reach: number,
	Arrow: number,
	Kind: string,
	Began: string,
	Ends: string,
	Fuel: string,
	Signal: string,
	Out: string,
	Brush: { Kind: string, Burnt: string, Share: number, Height: number, Reach: number },
	Quench: string,
	QuenchDepth: number,
}

export type Piece = BasePart | Bone

return {}
