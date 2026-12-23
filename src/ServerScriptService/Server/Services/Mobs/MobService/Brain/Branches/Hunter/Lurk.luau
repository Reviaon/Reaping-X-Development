return {
	Needs = "lurk",

	Build = function(B)
		return B.Sequence({
			B.Condition("Lurking"),
			B.State("Lurk"),
		})
	end,
}
