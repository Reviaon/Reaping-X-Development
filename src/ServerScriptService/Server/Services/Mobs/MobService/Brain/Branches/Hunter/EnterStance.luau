return {
	Needs = "stance",

	Build = function(B)
		return B.Sequence({
			B.Condition("StanceShift"),
			B.State("Stance"),
		})
	end,
}
