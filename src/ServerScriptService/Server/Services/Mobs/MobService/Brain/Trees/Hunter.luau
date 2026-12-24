return function(B)
	return B.Selector({
		B.Branch("Disabled"),
		B.Branch("Evacuate"),
		B.Branch("LeaveStartArea"),
		B.Branch("LeaveStance"),

		B.Sequence({
			B.Condition("Fleeing"),
			B.State("Flee"),
		}),

		B.Branch("Hearing"),

		B.Sequence({
			B.Condition("IsReturning"),
			B.Inverter(B.Condition("PreyNoticed")),
			B.State("Return"),
		}),

		B.Sequence({
			B.Action("AcquireTarget"),
			B.Selector({
				B.Sequence({
					B.Condition("BeyondLeash"),
					B.Action("BeginReturn"),
					B.State("Return"),
				}),

				B.Branch("Creep"),
				B.Branch("Rally"),
				B.Branch("Alert"),
				B.Branch("Sidestep"),
				B.Branch("Lurk"),
				B.Branch("Scatter"),
				B.Branch("Regroup"),
				B.Branch("Gnaw"),

				B.Sequence({
					B.Condition("TargetUnreachable"),
					B.Inverter(B.Condition("TargetAtHand")),
					B.State("Stalk"),
				}),

				B.Sequence({
					B.Condition("TargetAbove"),
					B.State("Climb"),
				}),

				B.Branch("Ability"),
				B.Branch("EnterStance"),
				B.Branch("Breather"),

				B.Sequence({
					B.Action("ClaimAttackSlot"),
					B.Condition("TargetOpen"),
					B.Selector({
						B.Branch("Flank"),
						B.Branch("Attack"),
						B.Branch("Pounce"),
						B.State("Chase"),
					}),
				}),

				B.State("Orbit"),
			}),
		}),

		B.Sequence({
			B.Condition("Searching"),
			B.State("Search"),
		}),

		B.Branch("Prowl"),
		B.Branch("GoHome"),
		B.Branch("Feed"),
		B.Branch("Howl"),
		B.State("Wander"),
	})
end
