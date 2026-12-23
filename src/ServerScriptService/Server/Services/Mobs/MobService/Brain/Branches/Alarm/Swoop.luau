return {
	Needs = "swoop",

	Build = function(B)
		return B.Sequence({
			B.Condition("SwoopDue"),
			B.Branch("LandFirst", {
				next = B.Selector({
					B.Branch("Attack"),
					B.State("Chase"),
				}),
			}),
		})
	end,
}
