return {
	Build = function(B, options)
		return B.Selector({
			B.Sequence({
				B.Condition("Airborne"),
				B.State("Land"),
			}),
			options.next,
		})
	end,
}
