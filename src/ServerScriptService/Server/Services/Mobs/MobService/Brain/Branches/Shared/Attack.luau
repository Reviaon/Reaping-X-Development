return {
	Build = function(B)
		return B.Sequence({
			B.Condition("AttackInRange"),
			B.Condition("AttackReady"),
			B.State("Attack"),
		})
	end,
}
