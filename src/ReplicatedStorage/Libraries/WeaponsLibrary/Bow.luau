return {
	Rig = "DrawstringBowRig",
	RigAttachments = { "ArrowReload" },
	idle_while_moving = true,
	idle_priority = "Action2",
	finisher = false,
	base_damage = 10,
	hit_stop = 0,
	hitbox = { effect = "ProjectileHitLimb" },

	projectile = {
		animations = {
			draw = "BowAim",
			hold = "BowAimIdle",
			fire = "BowFire",
			reload = "BowArrowEquip",
		},
		starts = { --@ Seconds into a clip it starts from
			fire = 5 / 60, --@ The string's snap; earlier frames only pull further after the arrow has already left
		},
		speeds = { --@ Clip playback per phase before the tier's `draw` multiplier
			draw = 1 / 3, --@ The 0.5 s draw stretched to 1.5 s, where `Weapons.Bow.Charge`'s creak peaks as the string reaches full; tiers pitch the sound up with the draw
		},
		nock = {
			part = "Arrow",
			idle = "ArrowIdle",
			aim = "ArrowAim",
			reload = "ArrowReload",
			reappear_at = 0.5,
		},

		release_at = 0,
		model = "Arrow",
		flammable = true, --@ Its arrow can be lit at a fire (`World/Fire`), and then sets whoever it hits alight
		quiver = "Quiver", --@ `Storage.Models.Quivers` model worn while this weapon is owned; its arrow slots are the ammo. Left out, arrows never run out
		
		speed = 250,
		gravity = 0.35,
		drag = 0.16, --@ Share of its speed the air takes each second, so a long shot falls steeper at the end
		max_range = 400,
		hit_radius = 0.75, --@ Studs round the arrow's path that still catch a body; a near miss locks onto the nearest limb it brushes
		fire_interval = 1.6,

		tiers = {
			Wooden = { draw = 1, speed = 260, gravity = 0.32 },
			Stone = { draw = 1.2, speed = 280, gravity = 0.28 },
			Diamond = { draw = 1.4, speed = 300, gravity = 0.24 },
		},

		sounds = { --@ SoundLibrary paths, played from the archer; how the arrow looks, sounds and lands is `ProjectileLibrary/Looks/Arrow`
			draw = "Weapons.Bow.Charge",
			reload = "Weapons.Bow.Load",
			quick = "Weapons.Bow.QuickFire", --@ Loosed straight out of the draw
			charged = "Weapons.Bow.ChargedShot", --@ Loosed from a held, full draw
		},
		aim_fov = -8,
		aim_line = "Subtle",
		drop_aim = true, --@ An arrow comes down straight under the sight's dot, whatever lies behind the target
		hold_shake = 1, --@ The arms tire at full draw and tremble more the longer it is held; the aim itself stays steady
		lean = true, --@ Q and E lean out to the side while aiming
		release_shake = "BowRelease",
		sever_carry = 0.35,
		unblockable = true, --@ Arrows land through a block and a counter
		
		arm_pitch = {
			joints = { "Right Shoulder", "Left Shoulder" },
			max = 60,
			rate = 14,
			axis = "Aim", --@ Turns both arms together across the aim; the shoulder line runs along the arrow in a bow stance
		},

		stances = { --@ Clip sets that replace `animations` while the archer has the status; the first that applies wins
			{
				status = "IsSliding", --@ Arms and bow only, so the slide keeps the body: the crouch aim's arms pointing forward, set on the slide's shoulders
				animations = {
					draw = "BowSlideAim",
					hold = "BowSlideAimIdle",
					fire = "BowSlideFire",
					reload = "BowSlideArrowEquip", --@ The standing reach to the quiver, kept on the slide's torso, easing in from and back to the forward bow
				},
				speeds = {
					draw = 7 / 18, --@ The 0.58 s crouched draw stretched to the standing draw's 1.5 s
				},
			},
			{
				status = "IsCrouching",
				animations = {
					draw = "BowCrouchAim",
					hold = "BowCrouchAimIdle",
					fire = "BowCrouchFire",
					reload = "BowCrouchArrowEquip", --@ Stand-in: BowArrowEquip's arms, kept in world space over the crouched torso
				},
				moving = { --@ While walking, by direction; one name serves every direction
					draw = "BowCrouchAimMoving", --@ Stand-in: BowCrouchAim without its legs, so the walk below keeps stepping
					hold = {
						Forward = "BowCrouchAimWalkForward",
						Backward = "BowCrouchAimWalkBackward",
						Left = "BowCrouchAimWalkLeft",
						Right = "BowCrouchAimWalkRight",
					},
					fire = {
						Forward = "BowCrouchFireForward",
						Backward = "BowCrouchFireBackward",
						Left = "BowCrouchFireLeft",
						Right = "BowCrouchFireRight",
					},
				},
				under = { "draw", "fire" }, --@ Phases that play over the hold clip, which keeps their legs
				hold_shake = 0.5, --@ Braced: half the standing shake
				flight = { speed = 1.2, gravity = 0.4 }, --@ Shares of the tier's own: a flatter, faster arrow that falls about a quarter as far
				speeds = {
					draw = 7 / 18, --@ The 0.58 s crouched draw stretched to the standing draw's 1.5 s
				},
			},
		},
	},
}
