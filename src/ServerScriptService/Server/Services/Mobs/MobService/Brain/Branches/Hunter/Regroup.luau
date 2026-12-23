return {
	Needs = "dash.regroup",

	Build = function(B)
		return B.Sequence({
			B.Condition("Regrouping"),
			B.State("Dash", { args = { kind = "regroup" } }),
		})
	end,
}
