return {
	tree = "Hunter", --@ MobService.Brain.Trees module
	scale = 1, --@ Model:ScaleTo factor
	health = 100,
	corpse_time = 3, --@ Seconds the body stays
	ragdoll = nil, --@ Bone ragdoll built when it dies (BoneRagdollService): { knockdown, segments ={ { name, from, to, chain, parent, across, padding, round, drives, cone, twist, friction } } } (`MobTypes.Ragdoll`); `chain` makes one segment per listed bone; knockdown = true also ragdolls it on finishers and pushes; nil dies without one

	walk_speed = 9, --@ Wander, return and circle speed
	run_speed = 26, --@ Chase speed
	chase_speed = "run_speed", --@ Speed key (or studs/s) Chase runs at
	chase_walk_within = nil, --@ Studs from its target inside which Chase slows to walk_speed (walks the last stretch); nil runs all the way
	acceleration = 40,
	deceleration = 46,
	turn_speed = 6, --@ Radians per second
	turn_responsiveness = 25,

	detect_range = 75, --@ Studs it notices players from
	lose_range = 110, --@ Studs it drops its target past
	leash_range = 150, --@ Studs from home a mob with no prey heads back past
	hunt_range = 400, --@ Studs from home a hunt gives up past unless it was just hit; it then retreats without looking until back within leash_range
	return_run = 60, --@ Studs from home past which a returning mob runs instead of walking
	home_radius = 6, --@ Studs from home that count as home
	search = { --@ What it does after losing its prey; false gives up on the spot
		time = 8, --@ Seconds it hunts around the last place it or a packmate saw the prey
		radius = 14, --@ Studs around that place it sniffs through
	},
	
	soft_aggro = { --@ Hit by a projectile from far off (Jae: players can bait other players into mobs): it doesn't know who fired, so instead of aggroing the shooter it walks the way the shot came from and targets whoever it notices on the way (`Combat/Reactions/Shot`); false always aggroes the shooter
		range = nil, --@ Studs; a shooter nearer than this (nil: detect_range), or one it already hunts, is aggroed outright
		reach = 90, --@ Most studs it heads toward where the shot was fired from
		speed = "walk_speed", --@ Speed key or studs/s it heads off at (Jae: walking)
		time = 16, --@ Seconds it keeps looking before it gives up and goes home
		radius = 18, --@ Studs it looks around at the end of the way
		pack = 45, --@ Studs: packmates this close with no target go along; 0 for none
	},

	turning = false, --@ Turning with weight while it travels (states with `Travels`: prowl, search, creep, wander, return; `Body/Movement/Travel`): { radius, tight, most, swing, ease, slow, yield } (`MobTypes.Turning`); false turns on the spot at `turn_speed`
	tread = nil, --@ Pushing and flattening grass under its whole body (`EnvironmentHandler/Foliage/Grass`); nil decides by size (`Config.Settings.TreadRadius`) and never for one that flies
	bend = false, --@ Bending its body into a turn and looking round with its head (`Body/Gaze`, drawn by the client's `MobPoseHandler`): { bones, curve, most, look, glance } (`MobTypes.Bend`)
	hearing = false, --@ Reacting to noises (`NoiseService`: voice chat): { kinds = { [kind] = { aggro, hunt } }, quiet, refresh, blur, pack, speed, ease, time, radius } (`MobTypes.Hearing`); inside `aggro` studs it attacks whoever made it, inside `hunt` it searches toward it. The `Hearing` branch puts it in a tree; the Hunter tree has it
	prowl = false, --@ Hunting as a pack instead of waiting at home (Hunter tree, `Brain/Prowl`): { first, rest, time, range, leg, turn, pause, howl, speed, lope, stray, file, scent } (`MobTypes.Prowl`); its home moves along with it
	creep = false, --@ Closing in unseen on a player it noticed before attacking (Hunter tree, `Combat/Creep`): { strike, speed, patience, nerve, view, seen, spread, forget } (`MobTypes.Creep`)

	healing = { --@ Slow healing at home once calm (no prey, not returning or searching); false never heals
		rate = 0.02, --@ Share of max health regained per second
		delay = 10, --@ Seconds after its last hurt before healing starts
		range = nil, --@ Studs from home it heals within; nil is wander_radius
	},

	spawn = { --@ How MobSpawnService zones spawn it; a zone's Cap and Respawn attributes override
		group = { 1, 1 }, --@ How many spawn together, rolled per wave
		respawn = 45, --@ Seconds after the last kill before a cleared zone spawns again
		spread = 16, --@ Studs around the first spawn point the rest of the group lands within
	},
	
	sight = { --@ Line of sight for noticing and keeping targets; false sees through everything
		interval = 0.3, --@ Seconds one look at a target stays fresh
		memory = 6, --@ Seconds it keeps a target it can't see; any packmate's sighting renews it
		hear_range = 18, --@ Studs it senses players within, walls or not
		eye_height = 1.5, --@ Studs above its root it looks from
	},
	sneak = { --@ How a sneaking (crouching) player is sensed; false ignores sneaking
		notice = 5, --@ Studs a sneaker is noticed within, seen or not; further off they only confuse it (the `confuse` mark) until they attack or come this close
		forget = 6, --@ Seconds a noticed sneaker stays noticed by sight and hearing as normal, renewed every time it senses them; after that sneaking hides them again
		lose = 25, --@ Studs: when a player it hunts goes into hiding in grass (`Stealthed`) farther off than this, it loses them (threat, target, sightings and the sneak alert all forgotten); closer, it saw them hide and keeps on
	},

	threat = { --@ Who it fights once provoked: a decaying ledger per player
		decay = 12, --@ Seconds a player's threat takes to fade to zero
		provoke = 60, --@ Threat for any hostile act (hit, push, tackle, rally call)
		damage = 10, --@ Extra threat per point of damage dealt
		proximity = 30, --@ Most bonus for standing close; fades out at detect_range
		min_dwell = 1.5, --@ Seconds it keeps a new focus before it may switch
		switch_margin = 0.3, --@ A challenger needs this much more threat to take focus
		unreachable = { height = 10, after = 3, scale = 0.25 }, --@ Scales threat of a target it can't path to, or held height above it for after seconds
	},

	path = { --@ Pathfinding for chase, return and stalk; false keeps straight lines only
		min_distance = 12, --@ Closer than this it runs straight without probing
		plan = 90, --@ Studs past which a place (never a target) is pathfound from the start, instead of run at until something is in the way; straight lines that long end on hillsides
		climb = { height = 7, within = 45, after = 0.5 }, --@ A target standing this many studs above it, this close on the ground, for this long: it looks for a way up at once instead of running underneath
		clearance = 0.5, --@ Studs a path keeps from walls and trunks, past its own width; where that doesn't fit it squeezes through
		probe_range = 12, --@ Studs past its nose the lane probe reaches
		probe_scale = 0.6, --@ Lane probe radius as a share of the body radius
		probe_interval = 0.4, --@ Seconds between lane probes while running straight
		stuck_time = 1, --@ Seconds without covering stuck_step that count as stuck
		stuck_step = 2, --@ Studs of travel that reset the stuck timer
		repath = 0.75, --@ Fewest seconds between path requests
		retarget = 10, --@ Studs the goal may drift before the path is replanned
		waypoint_reach = 4, --@ Studs that consume a waypoint (at least body radius + 1.5)
		attempts = 3, --@ Stuck replans in a row without closing in before the target counts as unreachable
		recheck = 4, --@ Seconds before an unreachable target is tested again
		agent_height = 6, --@ Pathfinding agent height
		can_jump = false, --@ Pathfinding agent may jump
	},
	patience = { --@ How it takes to a player it can see but can't reach (`Combat/Interest`, the `Stalk` state); false waits below for as long as it knows where they are
		seek = { 11, 16 }, --@ Seconds it looks for a way, going round to try each side
		linger = { 13, 20 }, --@ Seconds it then wanders about below, less and less keen
		stagger = 5, --@ Seconds between the first and last of a pack to turn away
		ignore = 40, --@ Seconds it then takes no notice of that player
		moved = 14, --@ Studs they move that make them worth another try before that
		hurt = 3, --@ Seconds of patience each hit from up there costs it
		ring = { 5, 42 }, --@ Studs round the player it looks for ways up in
		hang = { 14, 38 }, --@ Studs round the player it wanders about in
		level = 12, --@ Most studs up or down it wanders while there
		speed = 1.5, --@ Times `walk_speed` it moves at while looking for a way
		pause = { 0.5, 1.3 }, --@ Seconds it stops at each, looking up at them
		rest = { 1.6, 4.5 }, --@ Seconds it stops while wandering about
	},
	chase_lead = 0.45, --@ Seconds of target movement it cuts ahead of
	vault = { --@ Hopping over a low obstacle in its way while it moves (`Body/Movement/Vault`); the lane probe treats a hoppable one as clear, so it hops instead of pathing round; false never hops
		height = nil, --@ Tallest obstacle it hops, in studs above its feet; nil is its body height
		step = nil, --@ Obstacles lower than this it walks over; nil is half its HipHeight
		clearance = 0.75, --@ Studs its feet clear the top by
		length_clear = 0.3, --@ Share of its half length, ahead of and behind its root, that clears the top too; long bodies arc higher
		span = 8, --@ Studs past the face (on top of its own length) it looks for the far side; a longer top is a ledge it lands on
		drop = 6, --@ Most studs below its feet the far side may be
		look = 0.3, --@ Seconds of travel ahead it looks
		takeoff = 1.5, --@ Studs between its nose and the obstacle when it leaves the ground
		min_speed = 5, --@ Slower than this it doesn't hop
		gravity = 140, --@ Studs/s/s: a hop lasts the time this gravity takes over its height, never longer; a hop too long to cover in that time at `launch` arcs higher instead of slower
		launch = "run_speed", --@ Speed key (or studs/s): the least it covers in the air, so a walking or slowed mob still bursts over instead of drifting in slow motion
		cooldown = 0.3, --@ Seconds after a hop before the next
		animation = nil, --@ Clip played in the air; nil keeps its locomotion clip
		lift = 0, --@ Clip time it starts at: the clip's lift-off frame
		land = nil, --@ Clip time reached at touchdown, re-timed to the airtime; nil plays at 1x
		blend = 0.15, --@ Seconds the clip fades out on landing
	},

	wander_radius = 28,
	wander_pause = { 1.5, 4 }, --@ Seconds idle between roams
	idle_action_chance = 0.35, --@ Chance an idle_actions clip plays

	attack_range = nil, --@ Studs root to root; nil derives it
	attack = {
		speed = 1, --@ Scales every combo timing
		windup = 0.35, --@ Seconds to the hit
		recovery = 0.25, --@ Seconds after the hit
		cooldown = 0.1,
		damage = 10,
		reach = nil, --@ Studs ahead of the root; nil derives it
		reach_from = 0, --@ Studs ahead of the root the hit starts
		reach_height = 0, --@ Studs above the root the hit line runs; a short mob raises it to a player's chest
		radius = 4, --@ Studs around the reach line
		step_in = 12, --@ Windup walk-in speed; 0 holds still
		step_in_lead = nil, --@ Seconds before the hit the step-in surges; nil walks in from the start
		step_in_ease = 0, --@ How the surge eases out to a stop at the hit: 0 holds step_in to the hit, 2 slows like (1 - t)^2
		step_in_rise = 0, --@ Share of the surge it spends easing up to step_in (smoothstep); 0 starts at full speed
		hitstun = nil, --@ Seconds; nil lasts until its next windup ends
		hitstun_slack = 0.2, --@ Seconds added to derived stuns
		back_off = nil, --@ { speed, animation, visual } for min_range hits
		reaction_weapon = "Melee", --@ WeaponsLibrary entry for knockback and hit effect
		reaction_combo = 1,
		combo_reset = 2.5, --@ Seconds idle before the combo restarts
		combo = {}, --@ Per-hit overrides by combo index
		grab = nil, --@ Set per combo index: an `abilities` name whose cinematic a hit plays instead of knocking back
		unblockable = false, --@ Lands through a block and a counter
	},

	launch_stun = 0.45, --@ Seconds a launch stuns it when it can't ragdoll

	launch = { --@ Fills any hit with `launch`
		ragdoll = 1.2,
		recovery = 0.5, --@ Seconds of hit immunity after
		speed = 40,
		lift = 22,
		spin = 360,
	},

	pounce = { --@ Mid-range gap closer; false turns it off
		range = nil, --@ nil derives it from attack_range
		windup = 0.3,
		duration = 0.45,
		speed = 58,
		lead = 0.35, --@ Seconds of target movement it aims ahead
		cooldown = 3.5,
		animation = nil, --@ Windup tell
		min_range = nil, --@ Studs closer than which it never pounces; nil is attack_range
		chance = nil, --@ Per check; nil always pounces when ready
		retry = 1, --@ Seconds before rolling again after a failed chance
		arc = nil, --@ { height, hold, resume, home }: a hop clip (`animation`) flown as a real arc from lift-off (`windup`, clip time) for `duration` seconds, landing `stop` studs short of the target, then the clip blends out over `blend` into the chase; nil runs it along the ground at `speed`
		stop = nil, --@ Studs short of the target an arc pounce lands; nil is attack_range
		blend = 0.15, --@ Seconds an arc pounce's clip fades out on landing
		max_speed = nil, --@ Caps the gap an arc pounce covers at this times `duration`
	},

	dash = { --@ Quick hops; false turns them all off
		speed = 46,
		recovery = 0.12,
		playback = 1.6,
		visual = nil, --@ Timeline played with every dash
		animations = { Left = "DashLeft", Right = "DashRight", Back = "DashBack" },
		retreat = 14, --@ Studs it hops back when a held victim escapes (a cinematic outcome with Retreat)
		retreat_pause = 1.5, --@ Seconds after that hop before it attacks or pounces again
		dodge = { --@ Hopping out of a swing
			chance = 0.3,
			retry = 0.8, --@ Seconds it ignores swings after passing
			cooldown = 4,
			range = 15,
			arc = 120, --@ Degrees in front of the swinger
			distance = 11,
			iframes = 0.3,
			escape = 0.3, --@ Chance it breaks a combo string
		},
		flank = { --@ Hopping around a guard
			chance = 0.45,
			retry = 1,
			cooldown = 4,
			angle = { 110, 150 }, --@ Degrees around the target it ends at
			range = nil, --@ nil is twice attack_range
			radius = nil, --@ nil is attack_range
			run_chance = 0.4, --@ Chance it runs wide instead of dashing
			posture = nil, --@ "ground": a mob with a `stance` drops out of it and always runs round facing its path; the Hunter tree shifts it back into the stance after
			run_radius = 1.5,
			step = 40, --@ Degrees it aims ahead per tick
			timeout = 2,
		},

		sidestep = { --@ Hopping off a drawn aim line
			chance = 1, --@ Per draw
			react = { 0.35, 0.8 }, --@ Seconds aimed at before it moves
			cooldown = 4,
			range = 90,
			margin = 2, --@ Studs past its body that count as on the line
			distance = 18, --@ Least studs the hop covers
			interrupts = { "Pounce" }, --@ Locked states it may cut short

			release = { --@ Hopping on a shot's release
				chance = 1, --@ Per release
				dodge = 0.6, --@ Seconds arrows pass through it
			},
		},
		regroup = true, --@ Hops back out after a stun
	},

	circling = nil, --@ The ring Orbit keeps while its target can't be attacked; nil is `pack`, or for a mob without one a ring derived from its reach that it walks round without repositioning

	abilities = nil, --@ Named special attacks; `follow_up = true` marks one only reached through another cinematic's `Then`, `cast_visual` is a timeline played as its clip starts, `posture = "ground" | "stance"` limits it to one side of `stance`, and `faced` (degrees) only lets it fire while the target looks at the mob
	tempo = false, --@ Breaking off between flurries so a lone fighter isn't attack after attack (Combat/Tempo): { flurry = { min, max } attacks, moves = { strafe, back, dash = weight }, strafe = { time, step, speed }, back = { distance, speed }, setup = { ability, chance, margin, speed, hold } or false }; dash reuses the `dash.retreat` hop, and setup backs out past an ability's min_range when the target is too close for it

	pack = { --@ Shared target, turn-taking, circling
		max_attackers = 1,
		bites_per_turn = nil, --@ nil is one full combo
		engage_time = 8, --@ Most seconds per turn
		rest_time = 1.5, --@ Seconds before it may engage again
		retreat_speed = 14,
		reposition_chance = 0.4, --@ Chance it sprints to a new spot instead of backing off
		reposition_arc = { 90, 150 },
		clearance = nil, --@ nil derives it
		orbit_radius = nil, --@ nil derives it
		orbit_drift = 0.5,
		break_in = { --@ A circler bites a player hitting its packmate
			after = { 1, 3 }, --@ Hits in a row
			window = 1.5, --@ Seconds between streak hits
			chance = 0.75,
			cooldown = { 2, 5 },
			bites = { 1, 3 },
		},
	},

	rally = false, --@ Calling for help when badly hurt
	feed = false, --@ Eating corpses when idle
	gnaw = false, --@ Huddling round a long-ragdolled target to chew on it, then scattering when it gets up: { animation, visual, marker, damage, remaining, distance, gnawers, speed, scatter = { run, spread, reposition_arc, settle } }

	evade = false, --@ Prey running from predators (Prey tree): { range, safe, watch, watch_time, distance, speed, refresh, startle, fan, predators }; runs inside range until all are past safe, then watches one inside watch for watch_time; players and whoever hurt it always count
	sleep = false, --@ Prey sleeping at home (Prey tree): { chance, wake_range, wake_speed, resettle, blend, animations = { lie, loop, wake } }
	lurk = false, --@ While its target is held in another pair scene and it isn't (Hunter tree, `States/Hunter/Lurk`): { band = { min, max } studs from the target's body, nip = { first, every, damage, animation, visual, windup, recovery, reach, speed, approach } }; it keeps to the band and now and then slides in to `reach`, bites (damage at `windup`) and backs out
	alert = false, --@ A clip it plays on getting a fresh target, before anything else (Hunter tree, `States/Hunter/Alert`): { animation, speed, hold, visual, cooldown, loop, loop_hold }; `loop` is a clip held facing the target for `loop_hold` seconds (rolled) after the first; a new target inside cooldown seconds of the last alert skips it
	swoop = false, --@ The Alarm tree's attack run: { first, every } seconds (rolled) between runs; it lands, closes in with Chase (chase_speed, then walk_speed inside chase_walk_within) and throws one `attack`, then takes off again
	flight = false, --@ Lifting off the ground (`Body/Flight`, the Alarm tree): { altitude, bob, climb, descent, band, speed, dart_speed, agility, hold, moves, pursue_beyond, pursue_speed, land, land_lift, land_settle, pace }; with a target it harries them in `States/Alarm/Flit`: weighted `moves` (drift, retreat, dart, hover, sweep) round them inside the `band` of distances, facing them on all but sweeps, curving at `agility` rad/s, each move at `altitude` + `bob`; past `pursue_beyond` it flies them down unfaced at `pursue_speed`; `Land` moves on `land_settle` seconds into its clip (default: the clip's length); pace is the studs/s its flight clips play at 1x, so they speed up with it; while lifted the `Engaged<Key>` clips are its flight set
	cry = false, --@ The alarm call (Alarm tree, `States/Alarm/Cry`): { start, loop, finish, air, air_finish, call, hold, air_hold, every, radius, kinds, shake }; with `air` it cries on the wing (taking off first if it is on the ground: `Conditions/Alarm/CryPoised`), looping `air` then playing `air_finish`; without it, it lands first; the first cry on a new target comes at once (`CriedAt` before `AggroAt`); while it cries the bird carries `IsCrying` and fires the `shake` visuals method; at `call` seconds every mob within radius (of `kinds`, nil for all) turns on its target; players aren't stunned
	greet = false, --@ A passive bird's visit to a player it notices (Alarm tree): { range, circle, flight, distance, startup, bow, hold, answer = { action, object, reach, offset, press, start, loop, duration, spacing, side }, follow, follow_distance, follow_altitude, fly_chance, cooldown, give_up }; it flies round them (`States/Alarm/Escort`, `flight` overriding parts of its flight), lands, walks up and bows (`States/Alarm/Greet`), where `answer` lets a player beside it interact (`Combat/Prompt`) to be stood `spacing` studs in front of it, square to it, and play their own gesture for `duration` seconds while it holds the bow (`Combat/Gesture`), tags along on foot or on the wing (`States/Alarm/Follow`), then leaves them alone for `cooldown` seconds
	startle = false, --@ An attack near a passive bird spooks it, hit or miss (`Combat/Startle`, `States/Alarm/FlyOff`): { range, near, duration, altitude, speed, distance }; a swing within range, or a shot passing within near studs, sends it flying off for duration seconds; a hit that lands provokes it instead
	mourn = false, --@ When one of its kind dies close by (`Combat/Mourn`): { radius, kinds }; it turns on the killer and its cry falls due at once
	stance = false, --@ A combat posture it shifts into on getting a target and out of on losing it (Hunter tree, `States/Hunter/Stance`): { enter, exit, enter_speed, exit_speed, blend }; while in it `Engaged<Key>` clips replace locomotion and hurt clips

	visuals = nil, --@ Effects module path for combo visuals
	clip_visuals = nil, --@ Animation key -> `visuals` method fired when that clip starts and every time it loops (`Body/Animation:Visual`), at the clip's playback speed; covers locomotion (`Idle`, `Run`, `EngagedIdle`...), idle actions and state clips. `{ visual, every, below }` fires it at most once per `every` seconds (for an effect that outlasts a short loop), and only while a flying mob is lifted at most `below` studs (for floor dust)
	footsteps = false, --@ Camera shake for players near it while a locomotion clip plays (client StepShakeHandler): { gaits = { [animations key] = { at, shake } }, range, min_weight }
	notice = { --@ Shown over its head the moment it notices a player (aggro, or prey startled by one); false shows nothing
		visual = "AttentionVfx", --@ Asset under Storage.Particles.UniversalVFX
		emit = "Notice", --@ The asset's Attachment only this mark plays; other marks' emit attachments are dropped, shared ones always play
		head = "Head", --@ Bone or part it sits on; the root when the rig has neither
		offset = Vector3.new(0, 1.5, 0), --@ Studs above the head the asset's centre sits, scaled with the mob
		cooldown = 8, --@ Fewest seconds between two notices from the same mob
		lifetime = 1.5, --@ Seconds the effect follows the head before it is removed
	},
	confuse = { --@ Shown over its head while it's idle and a player is within range but unnoticed: out of sight and beyond sight.hear_range; false shows nothing
		visual = "AttentionVfx",
		emit = "Confuse",
		range = 40, --@ Studs a hidden player makes it suspicious from
		head = "Head",
		offset = Vector3.new(0, 1.5, 0),
		cooldown = 10, --@ Fewest seconds between two confusions, and after a notice before one
		lifetime = 1.5,
	},

	animations = {}, --@ Key -> Animation name; `Engaged<Key>` (EngagedIdle, EngagedWalk, EngagedHurt1...) replaces that locomotion or hurt clip while engaged: in its `stance` if it has one, else while it has a target
	animation_speeds = {}, --@ Locomotion key -> playback multiplier on top of the speed match (Run = 1.5 plays the run clip 1.5x faster)
}
