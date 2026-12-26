return{
	Rig = "RockRig",
	plain = true, --@ No tiers, and never out of a Weapon Case
	fists = true, --@ Held in the hand, it is still the fists that hit and block

	hitbox = {
		effect = "BluntHit", --@ Impact particle under CombatVFX.Hit
	},

	throw = { --@ Hold right click to aim, left click to throw; everything left out comes from `Defaults.Throw`
		animations = { --@ The Dagger's: a one-handed throw over the shoulder
			draw = "DaggerThrowWindup",
			hold = "DaggerThrowHold",
			fire = "DaggerThrowRelease",
		},

		release_at = 5 / 60,
		damage = 9,
		speed = 115,
		gravity = 0.55,
		drag = 0.2,
		rebounds = true, --@ It sticks in nothing: it bounces, and lies where it stops
	},
}
