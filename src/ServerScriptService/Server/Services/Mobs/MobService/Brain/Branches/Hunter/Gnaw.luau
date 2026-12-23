return {
	Needs = "gnaw",

	Build = function(B)
		return B.Sequence({
			B.Condition("GnawReady"),
			B.State("Gnaw"),
		})
	end,
}
