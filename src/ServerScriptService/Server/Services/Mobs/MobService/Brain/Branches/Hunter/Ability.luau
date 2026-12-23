return {
	Needs = "abilities",

	Build = function(B)
		return B.Sequence({
			B.Condition("AttackReady"),
			B.Condition("AbilityReady"),
			B.Condition("LaneClear"),
			B.State("Attack", { args = { ability = true } }),
		})
	end,
}
