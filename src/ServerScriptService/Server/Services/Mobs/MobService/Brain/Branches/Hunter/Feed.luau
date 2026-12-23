return {
	Needs = "feed",

	Build = function(B)
		return B.Sequence({
			B.Condition("FoodNearby"),
			B.State("Feed"),
		})
	end,
}
