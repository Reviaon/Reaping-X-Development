return {
	Needs = "rally",

	Build = function(B)
		return B.Sequence({
			B.Condition("RallyReady"),
			B.State("Rally"),
		})
	end,
}
