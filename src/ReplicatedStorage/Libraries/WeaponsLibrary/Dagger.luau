return{
	Rig = "DaggerRig",
	MaxCombo = 5,
	base_damage = 4, --@ Health taken per hit that lands; a table keyed by combo index varies it per hit

	--@ Rig attachments carried onto the matching character limb; VFX modules emit off these by name
	RigAttachments = { "Spin" },
	
	attack_speed = 1.2,

	attack_cooldown = 0.5,
	attack_cooldown_final = 1,

	ease_out = 0.1, --@ How long to ease out the animation speed to 0 at the end of the attack
	ease_fade = 0.25, --@ How long to fade out the animation after the ease out has completed
	
	attack_duration = {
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
		size = Vector3.new(5, 5, 6),
		offset = Vector3.new(0, 0, -3.25),
		duration = 0.1,
		max_targets = -1,
		effect = "BladeHit", --@ Impact particle under CombatVFX.Hit
	},

	throw = { --@ Hold right click to aim, left click to throw; everything left out comes from `Defaults.Throw`
		release_at = 5 / 60, --@ Its release clip lets go after frame 5
		damage = 14,
		speed = 150,
		gravity = 0.35,
		drag = 0.3, --@ Turning end over end, it slows sooner
	},
}
