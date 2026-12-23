return {
	Build = function(B)
		return B.Sequence({
			B.Condition("IsDisabled"),
			B.State("Disabled", { force = true }),
		})
	end,
}
