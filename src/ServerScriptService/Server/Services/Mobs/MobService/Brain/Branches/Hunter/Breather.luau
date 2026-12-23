return {
	Needs = "tempo",

	Build = function(B)
		return B.Selector({
			B.Sequence({
				B.Condition("BreatherDue", { kind = "dash" }),
				B.State("Dash", { args = { kind = "retreat" } }),
			}),
			B.Sequence({
				B.Condition("BreatherDue"),
				B.State("Breather"),
			}),
		})
	end,
}
