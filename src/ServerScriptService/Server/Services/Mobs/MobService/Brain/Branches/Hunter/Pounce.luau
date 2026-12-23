return {
	Needs = "pounce",

	Build = function(B)
		return B.Sequence({
			B.Condition("PounceReady"),
			B.Condition("LaneClear"),
			B.State("Pounce"),
		})
	end,
}
