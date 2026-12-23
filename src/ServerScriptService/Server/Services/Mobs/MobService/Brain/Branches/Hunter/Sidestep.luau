return {
	Needs = "dash.sidestep",

	Build = function(B)
		return B.Sequence({
			B.Condition("ProjectileIncoming"),
			B.State("Dash", { args = { kind = "sidestep" }, force = true }),
		})
	end,
}
