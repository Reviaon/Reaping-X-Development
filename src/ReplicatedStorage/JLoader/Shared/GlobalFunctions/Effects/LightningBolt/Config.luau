local Types = require("./Types")

return {
	Cache = 200, --@ Bolt parts made when a cache opens without a size
	Segments = 30, --@ Parts a bolt is drawn with when none is given

	Defaults = { --@ Every bolt starts with these; any can be changed while it's drawn
		Enabled = true, --@ False hides the bolt without giving its parts back
		Curve0 = 0, --@ Studs the path bows out along the start point's axis
		Curve1 = 0, --@ Studs the path bows in along the end point's axis
		MinRadius = 0, --@ Least studs a kink strays from the path
		MaxRadius = 2.4, --@ Most studs a kink strays from the path
		Frequency = 1, --@ Kinks along the length; lower is smoother
		AnimationSpeed = 7, --@ How fast the kinks travel; 0 holds the shape still
		Thickness = 1, --@ Studs across at the widest
		MinThickness = 0.2, --@ Least share of `Thickness` a segment is drawn at
		MaxThickness = 1, --@ Most share of `Thickness` a segment is drawn at
		MinTransparency = 0, --@ Transparency at the brightest
		MaxTransparency = 1, --@ Transparency at the dimmest
		PulseSpeed = 2, --@ The lit band reaches the end this many times a second
		PulseLength = 1000000, --@ Length of the lit band, in bolt lengths
		FadeLength = 0.2, --@ Length of the band's soft edges, in bolt lengths
		ContractFrom = 0.5, --@ Segments shorten once their transparency passes this; over 1 turns it off
		Color = Color3.new(1, 1, 1), --@ A Color3, or a ColorSequence that scrolls along the bolt
		ColorSpeed = 3, --@ How fast a ColorSequence scrolls
	},
} :: Types.Config
