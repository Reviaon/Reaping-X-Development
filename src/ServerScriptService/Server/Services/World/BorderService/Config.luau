--[[@
	**Border service config**: where the shell stands and what touching it does
	- Each arena's starting radius is `Border.Radius` in its `EnvironmentLibrary/Arenas` module
	- Touching is measured from a body's root: within `Contact.Reach` of the shell, it's hurt, thrown back toward the centre and ragdolled (Jae)
	- Bodies more than `Border.Config.Escape` outside are out of the arena (the lobby baseplate, Jae) and left alone, unless they were inside: then they're put back where they last were and struck
]]
local Types = require("./Types")

return {
	Lift = 0, --@ Studs the centre sits above the start platforms' middle

	Contact = {
		Reach = 3, --@ Studs inside the shell a root counts as touching it
		Safe = 2, --@ Studs inside `Reach` a root must be for its spot to be kept as where it's put back if it turns up past `Border.Config.Escape` outside (a teleport or fling past the wall)
		Poll = 0.1, --@ Seconds between checks
		Cooldown = 0.8, --@ Seconds before the same body can be struck again
		Damage = 10, --@ Health taken by a touch
		Outside = 20, --@ Health taken instead when the root is wholly outside the shell
		Stun = 0.3, --@ Seconds of `IsStunned` after a touch that couldn't ragdoll them (the ragdoll stuns for its own length)
		Launch = { --@ Thrown back toward the centre and ragdolled (Jae), as a finisher (`CombatService:ApplyFinisher`): seconds ragdolled, hit immunity after getting up, studs a second back and up, degrees of tumble
			ragdoll = 1.2,
			recovery = 0.4,
			speed = 36,
			lift = 18,
			spin = 180,
		},
		Knock = { --@ Knockback toward the centre (as `KnockbackService` recipes) for a body that can't be ragdolled
			speed = 70,
			duration = 0.35,
			falloff = 0.3,
			rampIn = 0.02,
		},
	},
} :: Types.Config
