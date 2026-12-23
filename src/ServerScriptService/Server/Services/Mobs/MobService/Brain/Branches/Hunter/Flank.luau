return {
	Needs = "dash.flank",

	Build = function(B)
		return B.Sequence({
			B.Condition("FlankReady"),
			B.State("Dash", { args = { kind = "flank" } }),
		})
	end,
}
