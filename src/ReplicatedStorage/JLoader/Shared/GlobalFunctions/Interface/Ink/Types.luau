export type Dot = {
	Frame: Frame,
	Edge: UIStroke,
}

export type Stroke = {
	Frame: Frame,
	Edge: UIStroke,
}

export type Arc = {
	Frame: Frame,
	Line: UIStroke,
	Edge: UIStroke,
	LineSweep: UIGradient,
	EdgeSweep: UIGradient,
}

export type GlyphLook = {
	Turn: number,
	Thickness: number,
	Edge: number,
	Strokes: { { number } },
}

export type Glyph = {
	Look: GlyphLook,
	Strokes: { Stroke },
}

export type Picture = {
	Label: ImageLabel,
	Sweep: UIGradient,
	Pixels: number?,
}

export type Text = {
	Label: TextLabel,
	Edge: UIStroke,
	Mark: number,
}

export type TextLook = {
	Weight: Enum.FontWeight,
	Size: number,
	Color: Color3,
	Font: string?,
	Edge: { Width: number, Opacity: number }?,
}

export type Config = {
	Palette: { Bone: Color3, White: Color3, Blood: Color3 },
	Font: string,
	Edge: { Color: Color3, Width: number, Mark: number, Text: number },
	Hidden: number,
	Cut: number,
}

return {}
