--[[@
	**Sight**: a straight line along the shot that fades out, with no landing marker. It shows exactly where the shot points but not how far it drops, so range is the archer's call (the bow's crouched aim).
]]
return {
	Straight = true, --@ Drawn without gravity, along the launch direction
	Length = 90, --@ Studs the line runs before it has faded out; shorter where it meets a surface

	Color = Color3.fromRGB(235, 235, 225),
	LightEmission = 0.3,
	Segments = 8,

	Width = {
		Start = 0.05,
		Finish = 0.02,
	},

	Transparency = { --@ Along the line, fully faded at its end
		{ 0, 1 },
		{ 0.04, 0.55 },
		{ 0.4, 0.72 },
		{ 1, 1 },
	},
}
