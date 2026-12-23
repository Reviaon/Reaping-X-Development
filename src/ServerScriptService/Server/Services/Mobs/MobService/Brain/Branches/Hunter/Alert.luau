return {
	Needs = "alert",

	Build = function(B)
		return B.Sequence({
			B.Condition("Alerting"),
			B.State("Alert"),
		})
	end,
}
