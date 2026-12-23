return {
	Needs = "greet",

	Build = function(B)
		return B.Sequence({
			B.Condition("Visiting"),
			B.Selector({
				B.Sequence({
					B.Condition("VisitStage", { stage = "circle" }),
					B.State("Escort"),
				}),
				B.Sequence({
					B.Condition("VisitStage", { stage = "greet" }),
					B.Branch("LandFirst", { next = B.State("Greet") }),
				}),
				B.State("Follow"),
			}),
		})
	end,
}
