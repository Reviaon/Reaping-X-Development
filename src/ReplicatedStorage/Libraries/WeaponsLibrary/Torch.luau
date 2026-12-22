return{
	Rig = "TorchRig",
	MaxCombo = 5,
	base_damage = 2, --@ A stick: it is the fire that hurts
	plain = true, --@ No tiers, and never out of a Weapon Case

	flame = { --@ Lit at a fire (`FireService/Held`), it lights what it hits and what it is held to; put away, it goes out
		seconds = 180, --@ How long it burns before it needs a fire again
		wick = "VFXOrigin_Wick", --@ Attachment on the rig's mesh it burns at
	},

	attack_speed = 1.1,

	attack_cooldown = 0.5,
	attack_cooldown_final = 1,

	ease_out = 0.1, --@ How long to ease out the animation speed to 0 at the end of the attack
	ease_fade = 0.25, --@ How long to fade out the animation after the ease out has completed

	attack_duration = { --@ The Dagger's clips, until the torch has its own
		0.617,
		0.683,
		0.567,
		0.683,
		1.4,
	},

	light_impulse = {
		speed = 7,
		duration = 0.8,
		falloff = 0.5,
		priority = 1, --@ Higher priority impulses cannot be stomped by lower ones (see PhysicsService.ApplyImpulse)
		influence = 0.65, --@ Share of the player's walk speed that stays live during the push

		impulse_delay = { --@ When to apply the impulse after the attack has started (useful for syncing with animation events)
			0.383,
			0.450,
			0.267,
			0.417,
			0.450
		}
	},

	hitbox = {
		shape = "Box",
		size = Vector3.new(5, 5, 5.5),
		offset = Vector3.new(0, 0, -3),
		duration = 0.1,
		max_targets = -1,
		effect = "BluntHit", --@ Impact particle under CombatVFX.Hit
	},
}
