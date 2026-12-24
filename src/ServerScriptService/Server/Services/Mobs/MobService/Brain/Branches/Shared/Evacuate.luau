return {
	Build = function(B)
		return B.Sequence({
			B.Condition("DisasterNear"),
			B.State("Evacuate"),
		})
	end,
}
