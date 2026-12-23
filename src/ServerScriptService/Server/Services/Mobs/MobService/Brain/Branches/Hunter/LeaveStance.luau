return {
	Needs = "stance",

	Build = function(B)
		return B.Sequence({
			B.Condition("StanceShift", { exit = true }),
			B.State("Stance"),
		})
	end,
}
