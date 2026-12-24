return {
	Needs = "prowl",

	Build = function(B)
		return B.Sequence({
			B.Condition("Prowling"),
			B.Selector({
				B.Branch("Feed"),
				B.Branch("Howl"),
				B.State("Prowl"),
			}),
		})
	end,
}
