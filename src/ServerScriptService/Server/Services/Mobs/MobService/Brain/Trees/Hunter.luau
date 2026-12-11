return function(B)
	return B.Selector({
		B.Sequence({
			B.Condition("IsDisabled"),
			B.State("Disabled", { force = true }),
		}),

		B.Sequence({
			B.Condition("InStartArea"),
			B.Action("BeginReturn"),
			B.State("Return"),
		}),

		B.Sequence({
			B.Condition("StanceShift", { exit = true }),
			B.State("Stance"),
		}),

		B.Sequence({
			B.Condition("Fleeing"),
			B.State("Flee"),
		}),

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
				B.Sequence({
					B.Condition("RallyReady"),
					B.State("Rally"),
				}),
				B.Sequence({
					B.Condition("Alerting"),
					B.State("Alert"),
				}),
				B.Sequence({
					B.Condition("ProjectileIncoming"),
					B.State("Dash", { args = { kind = "sidestep" }, force = true }),
				}),
				B.Sequence({
					B.Condition("Lurking"),
					B.State("Lurk"),
				}),
				B.Sequence({
					B.Condition("Scattering"),
					B.State("Scatter"),
				}),
				B.Sequence({
					B.Condition("Regrouping"),
					B.State("Dash", { args = { kind = "regroup" } }),
				}),
				B.Sequence({
					B.Condition("GnawReady"),
					B.State("Gnaw"),
				}),
				B.Sequence({
					B.Condition("TargetUnreachable"),
					B.Inverter(B.Condition("AttackInRange")),
					B.State("Stalk"),
				}),
				B.Sequence({
					B.Condition("AbilityReady"),
					B.Condition("AttackReady"),
					B.Condition("LaneClear"),
					B.State("Attack", { args = { ability = true } }),
				}),
				B.Sequence({
					B.Condition("StanceShift"),
					B.State("Stance"),
				}),
				B.Sequence({
					B.Condition("BreatherDue", { kind = "dash" }),
					B.State("Dash", { args = { kind = "retreat" } }),
				}),
				B.Sequence({
					B.Condition("BreatherDue"),
					B.State("Breather"),
				}),
				B.Sequence({
					B.Action("ClaimAttackSlot"),
					B.Condition("TargetOpen"),
					B.Selector({
						B.Sequence({
							B.Condition("FlankReady"),
							B.State("Dash", { args = { kind = "flank" } }),
						}),
						B.Sequence({
							B.Condition("AttackInRange"),
							B.Condition("AttackReady"),
							B.State("Attack"),
						}),
						B.Sequence({
							B.Condition("PounceReady"),
							B.Condition("LaneClear"),
							B.State("Pounce"),
						}),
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

		B.Sequence({
			B.Condition("AwayFromHome"),
			B.Action("BeginReturn"),
			B.State("Return"),
		}),

		B.Sequence({
			B.Condition("FoodNearby"),
			B.State("Feed"),
		}),

		B.Sequence({
			B.Condition("HowlDue"),
			B.State("Howl"),
		}),

		B.State("Wander"),
	})
end
