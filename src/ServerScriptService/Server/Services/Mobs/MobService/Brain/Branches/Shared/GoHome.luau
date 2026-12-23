return {
	Build = function(B)
		return B.Sequence({
			B.Condition("AwayFromHome"),
			B.Action("BeginReturn"),
			B.State("Return"),
		})
	end,
}
