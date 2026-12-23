return {
	Needs = "howl",

	Build = function(B)
		return B.Sequence({
			B.Condition("HowlDue"),
			B.State("Howl"),
		})
	end,
}
