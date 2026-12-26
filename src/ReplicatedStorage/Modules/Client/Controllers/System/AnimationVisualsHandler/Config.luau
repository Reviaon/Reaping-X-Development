return {
	Animations = { "Storage", "Animations" },
	Assets = { "Storage", "Particles", "SceneVFX" },
	Parent = { "World", "Visuals" },
	LivePath = { "World", "Live" },
	AnchorAttribute = "PairSceneAnchor",

	Lifetime = 4,
	MinWeight = 0.1,
	Passed = 0.05, --@ Seconds behind the point a looped clip is entered at, past which a cue waits for the next time round
	Joined = 0.15, --@ Seconds; a clip that plays once and is joined part way (a vault) plays the last of an entry's cues it is past, unless its next is due this soon
	HoldFade = 0.2, --@ Seconds a Hold sound fades out over when its clip stops

	TorsoParts = { "UpperTorso", "Torso" },

	FullJump = {
		MinRise = 45,
		Window = 0.2,
	},

	Airborne = {
		GroundDistance = 3.4,
		MinTime = 0.15,
		MaxTime = 3,
		Fade = 0.3,
		Linger = 1,
		CutBy = { "WallRun", "CatHang", "CatHangOverhang", "ClimbPullUp", "ClimbCatch", "ClimbCatchLeft", "ClimbCatchRight" }, --@ Clips that end the flight without a landing: feet on a wall, hands on a ledge, or a vault over it
		CutFade = 0.1,
	},

	Visuals = {
		TackleMiss = {
			{ At = 0.08, Effect = "DiveMiss1" },
			{ At = 0.62, Effect = "DiveMiss2" },
		},

		Push = {
			{ At = 0.18, Effect = "StandingPush" },
		},

		UniversalSprintJump = {
			{ At = 0, Kick = "RunJump", FullJump = true },
			{ At = 0.12, Effect = "RunJump", Anchor = "Start", FullJump = true },
			{ At = 0, Effect = "StumbleRunJump", Follow = true, Airborne = true, FullJump = true },
		},

		SwimDive2 = { --@ The swim's dive leap out of the water: the sprint jump's afterimages along the flight; FullJump keeps them off the ordinary plunges that play this clip too
			{ At = 0, Effect = "StumbleRunJump", Follow = true, Airborne = true, FullJump = true },
		},

		UniversalHitReaction1 = {
			{ At = 0.05, Effect = "hit1", Attach = true },
		},

		UniversalHitReaction2 = {
			{ At = 0.07, Effect = "hit2", Attach = true },
		},

		UniversalHitReaction3 = {
			{ At = 0.05, Effect = "hit3", Attach = true },
		},

		TackleHitVictim = {
			{ At = 0.33, Effect = "DiveIntoGrappleFall" },
		},

		TackleVictimBack = {
			{ At = 0.37, Effect = "DiveIntoGrappleBackFall" },
		},

		TackleHitAttackerLoop = {
			{ Marker = "Hit", Effect = "grappleloophit", Anchor = "Partner" },
			{ At = 1.45, Effect = "grappleloophit", Mount = "Block", On = "Right Arm" },
		},

		TackleHitVictimBackLoop = {
			{ At = { 0.3, 0.917, 2.13, 2.7, 4.8 }, Effect = "BackGrappleVariantHit" },
		},

		GrabFailAttacker = {
			{ Marker = "Hit", Effect = "headlockgrabescapehit" },
			{ Marker = "Ragdoll", Effect = "headlockgrabescapehit2", Anchor = "Partner" },
		},

		GrabFailVictim = {
			{ At = 0.55, Effect = "headlockbreakneckdrop", Mount = "crack" },
			{ At = 1.1, Effect = "headlockbreakneckdrop" },
		},
	},

	Sounds = { --@ Clip -> SoundLibrary paths cued on it: At (seconds, or a list) or Marker as in Visuals; Hold stops the sound with the clip (alone: from the clip's start; with At: restarted each loop); Fade overrides HoldFade for that sound; Number picks that numbered variant; Gain times its volume; Anchor = "Partner" plays from the scene partner; Hold = "Scene" stops it when the pair scene ends instead; InScene only cues it inside a pair scene
		["M1s_M1 1"] = {
			{ At = 0.3, Sound = "Mobs.Wolf.Bite", Number = 1 }, --@ Peak (0.15 s in) on the bite's 29/60 contact at the combo's 1.2 speed
		},

		["M1s_M1 2"] = {
			{ At = 0.1, Sound = "Mobs.Wolf.Bite", Number = 2 }, --@ Peak 0.3 s in, contact 28/60
		},

		["M1s_M1 3"] = {
			{ At = 0.15, Sound = "Mobs.Wolf.Bite", Number = 3 }, --@ Peak 0.32 s in, contact 32/60
		},

		["M1s_M1 4"] = {
			{ At = 0.05, Sound = "Mobs.Wolf.Bite", Number = 4 }, --@ Peak 0.3 s in, contact 24/60
		},

		["M1s_Grab n throw"] = {
			{ Hold = true, InScene = true, Sound = "Mobs.Wolf.Shake" }, --@ The held victim shaken in the jaws, from the throw clip's start
		},

		ClawingBitingCombo = {
			{ Hold = true, Sound = "Mobs.Wolf.Mangle" }, --@ Looped under the maul, from the wolf, until the clip stops
		},

		EatingLoop = {
			{ Hold = true, Sound = "Mobs.Wolf.Eat" }, --@ Looped from the first frame of eating or gnawing; stops with the clip when the wolf moves on
		},

		M1s_Screech = {
			{ At = 132 / 60, Hold = true, Fade = 0.6, Sound = "Mobs.Wolf.Screech" }, --@ With the screech visual (WolfVisuals frame 132, the Begin marker); faded out as the clip ends
		},

		["M1s_Howl complete"] = {
			{ At = 24 / 60, Hold = true, Fade = 0.6, Sound = "Mobs.Wolf.Howl" }, --@ With the howl visual (WolfVisuals.HowlSettings frame 24, the jaw opening); faded out as the clip ends
		},

		M1s_DashL = {
			{ At = 10 / 60, Sound = "Mobs.Wolf.Dash" }, --@ Takeoff, with the first dust (WolfVisuals.DashSettings)
		},

		M1s_DashR = {
			{ At = 10 / 60, Sound = "Mobs.Wolf.Dash" },
		},

		M1s_DashB = {
			{ At = 10 / 60, Sound = "Mobs.Wolf.Dash" },
		},

		UniversalHeavyLand = {
			{ At = 0, Sound = "Movement.Land.Heavy" }, --@ The clip starts on the touchdown
		},

		WallRun = { --@ Up a wall: the clothes between the strides. The body landing on it and each foot are `FootstepHandler/Walls`
			{ At = { 0.24, 0.57 }, Sound = "Movement.ClothSfx", Gain = 0.55 },
		},

		ClimbPullUp = { --@ Over the top, from a hang or as a vault: the pull, the leg swung over, and standing up out of it
			{ At = { 0.1, 0.4, 0.72 }, Sound = "Movement.ClothSfx", Gain = 0.85 },
		},

		ClimbCatch = { --@ A ledge taken out of a fall: the arms jerk straight, then the body comes into the wall
			{ At = 0.06, Sound = "Movement.ClothSfx", Gain = 0.8 },
			{ At = 0.24, Sound = "Movement.ThudSfx", Gain = 0.5 },
		},

		ClimbCatchLeft = { --@ and with one hand torn off it: swung open, back into the wall, and the hand slapped down
			{ At = { 0.06, 0.3 }, Sound = "Movement.ClothSfx", Gain = 0.9 },
			{ At = 0.74, Sound = "Movement.ThudSfx", Gain = 0.6 },
			{ At = 0.92, Sound = "Movement.ClothSfx", Gain = 0.6 },
		},

		ClimbCatchRight = {
			{ At = { 0.06, 0.3 }, Sound = "Movement.ClothSfx", Gain = 0.9 },
			{ At = 0.74, Sound = "Movement.ThudSfx", Gain = 0.6 },
			{ At = 0.92, Sound = "Movement.ClothSfx", Gain = 0.6 },
		},

		TackleMiss = {
			{ Marker = "DiveMiss", Sound = "Abilities.Tackle.Miss" },
		},

		TackleHitAttacker = {
			{ Hold = "Scene", Sound = "Abilities.Tackle.FacePunch" }, --@ Front dive: one take from the grapple's first frame to its end
		},

		TackleHitAttackerBack = {
			{ Hold = "Scene", Sound = "Abilities.Tackle.FaceSlam" }, --@ Back dive: one take from the grapple's first frame to its end
		},

		Push = {
			{ At = 0.18, Sound = "Abilities.Push.Whiff" },
		},

		SprintPush = {
			{ At = 0.25, Sound = "Abilities.Push.Whiff" }, --@ PushLibrary.Sprint.HitboxDelay
		},

		GrabStartVictim = {
			{ At = 0.17, Sound = "Abilities.Grab.Hit" }, --@ Where the victim's head first jerks in the clip
		},

		GrabStruggleVictimLoop = {
			{ Hold = true, Sound = "Abilities.Grab.Loop" },
		},

		GrabFailAttacker = {
			{ Marker = "Hit", Sound = "Abilities.Grab.Fail" }, --@ The victim breaks free
		},

		GrabFailVictim = {
			{ At = 0.55, Sound = "Abilities.Grab.NeckDamaged" }, --@ The neck crack
		},
	},
}
