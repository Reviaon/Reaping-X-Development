return {
	Needs = "cry",

	Build = function(B)
		return B.Sequence({
			B.Condition("CryReady"),
			B.Selector({
				B.Sequence({
					B.Condition("LandToCry"),
					B.State("Land"),
				}),
				B.Sequence({
					B.Condition("CryPoised"),
					B.State("Cry"),
				}),
			}),
		})
	end,
}
