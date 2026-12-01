return {
	AttackDuration = 0.2,
	AttackCooldown = 0.3,
	ImpulseDelay = 0.2,

	BaseDamage = 4, 

	ImpulseSpeed = 30,
	ImpulseDuration = 0.2,
	ImpulseFalloff = 0.2,
	RampIn = 0.06, 

	KnockbackFace = true,
	KnockbackFaceResponsiveness = 100,

	HitboxDuration = 0.1,
	HitboxSize = Vector3.new(6, 5, 7),
	HitboxOffset = Vector3.new(0, 0, -4),
	HitboxShapes = { Box = true, Sphere = true, Cylinder = true },

	EaseOut = 0.1,
	EasePause = 0.05,
	EaseFade = 0.15,

	HitStop = 0.06, --@ Seconds a light attack's swing freezes on its first clean hit; not scaled by attack_speed

	MinAttackSpeed = 0.1,
	MaxAttackSpeed = 10,

	Finisher = {
		ragdoll = 1.5, --@ Seconds the victim stays ragdolled and stunned
		recovery = 0.5, --@ Seconds of hit immunity once the get-up ends (the get-up itself is always covered), so the victim acts first
		speed = 40, --@ Studs per second the victim is thrown away from the attacker
		lift = 32, --@ Studs per second of upward launch; 32 peaks about 2.6 studs up
		spin = 540, --@ Degrees per second the victim tumbles backward in the air; 0 leaves the tumble to the hit
		gravity = 1, --@ Share of gravity the ragdoll falls with while airborne; RagdollR6's own default is 0.55
	},

	Throw = { --@ What a weapon's `throw` leaves out; `%s` becomes the weapon's id
		animations = {
			draw = "%sThrowWindup",
			hold = "%sThrowHold",
			fire = "%sThrowRelease",
		},

		release_at = 4 / 60, --@ Seconds into the release clip the weapon leaves the hand; the uploaded clips keep it gripped from there, since the projectile takes over
		from = Vector3.new(2, 1, -4.5), --@ Where its tip starts, from the thrower's root (-Z forward), turned with the aim's pitch; keep it well inside RangedService's `OriginTolerance`

		damage = 18, --@ Health taken before the tier's multiplier
		speed = 130,
		gravity = 0.45,
		max_range = 250,
		fire_interval = 0.6,
		stick_depth = 1.2, --@ Studs the tip sinks into what it hits
		lodge_time = 3, --@ Seconds it stays in a body, or too high up to reach, before it falls

		sounds = { --@ SoundLibrary paths
			release = "Weapons.%s.Whiff",
			impact = { path = "Weapons.Bow.Impact" }, --@ The arrow's, until thrown weapons have their own
		},

		obstacle_effect = "ProjectileHitObstacle",
		aim_fov = -8,
		aim_lock = true, --@ Aims from the middle of the screen with ShiftLock's view, even with ShiftLock off; Roblox freezes the cursor while right click is held
		pause_idle = true, --@ Pauses the weapon's idle for the whole throw; the throw clips leave the legs alone, so its legs would show through
		aim_line = "Subtle",
		release_shake = "BowRelease",
		sever_carry = 0.35,
		unblockable = true, --@ Lands through a block and a counter, as arrows do

		arm_pitch = {
			joints = { "Right Shoulder", "Left Shoulder" },
			max = 35,
			rate = 14,
		},
	},

	Visuals = {
		Suffix = "Visuals",
		Path = "Combat.Weapons.",
	},
}
