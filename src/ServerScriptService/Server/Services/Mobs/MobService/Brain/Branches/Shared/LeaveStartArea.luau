return {
	Build = function(B)
		return B.Sequence({
			B.Condition("InStartArea"),
			B.Action("BeginReturn"),
			B.State("Return"),
		})
	end,
}
