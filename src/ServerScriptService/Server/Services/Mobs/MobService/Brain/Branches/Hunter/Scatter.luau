return {
	Needs = "gnaw.scatter",

	Build = function(B)
		return B.Sequence({
			B.Condition("Scattering"),
			B.State("Scatter"),
		})
	end,
}
