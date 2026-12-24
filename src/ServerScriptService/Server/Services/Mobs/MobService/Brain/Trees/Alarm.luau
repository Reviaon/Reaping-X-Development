return function(B)
	return B.Selector({
		B.Branch("Disabled"),
		B.Branch("Evacuate"),

		B.Sequence({
			B.Condition("IsReturning"),
			B.Branch("LandFirst", { next = B.State("Return") }),
		}),

		B.Sequence({
			B.Action("AcquireTarget", { provoked = true }),
			B.Selector({
				B.Sequence({
					B.Condition("BeyondLeash"),
					B.Action("BeginReturn"),
					B.State("Land"),
				}),

				B.Branch("Cry"),
				B.Branch("Swoop"),
				B.State("Flit"),
			}),
		}),

		B.Sequence({
			B.Condition("Startled"),
			B.State("FlyOff"),
		}),

		B.Branch("Visit"),

		B.Sequence({
			B.Condition("Airborne"),
			B.State("Land"),
		}),

		B.Branch("GoHome"),
		B.State("Wander"),
	})
end
