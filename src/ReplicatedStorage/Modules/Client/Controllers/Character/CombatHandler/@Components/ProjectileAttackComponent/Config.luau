return {
	Scope = "Projectile",
	Status = "IsAiming",
	Priority = Enum.AnimationPriority.Action3,
	OverPriority = Enum.AnimationPriority.Action4, --@ A stance phase that plays over its hold clip (`under`)
	CancelOn = { IsBlocking = true, IsRagdolled = true, IsDiving = true, IsSwimming = true, IsClimbing = true },
	RigPart = "RigPart", --@ Attribute the server puts on a held weapon's parts
	NockWeld = "@NockWeld",
	Grip = "Grip", --@ Attachment on an arrow whose frame the nock points and clips place; without one, the arrow's own centre
	Dip = 0.2, --@ Seconds a nocked arrow's tip is held in a fire before it catches
	Gutter = { Time = 5, Least = 0.35 }, --@ Seconds from the end a lit arrow's flame starts to sink, and how low it gets
	LitSound = "Environment.Fire.Light", --@ SoundLibrary path as an arrow on the string catches
	NockSettle = 1, --@ Seconds idle before the server's word on whether an arrow is on the string replaces this client's
	QuiverCommit = 1, --@ Most seconds a reloaded arrow stays out of the quiver while the server confirms it
	MuzzleSkin = 0.1, --@ Studs short of whatever the arrow's tip is already through that the shot starts

	Fades = {
		Draw = 0.1,
		Hold = 0.15,
		Fire = 0.05,
		Reload = 0.15,
		Stop = 0.25,
		Stance = 0.2, --@ A clip swapped mid-phase for another stance or direction
	},

	Stance = {
		MinMove = 0.1, --@ MoveDirection length that counts as walking
		SideAngle = 25, --@ Degrees off the side axis that still pick the side clip
		Settle = 0.12, --@ Seconds a new stance or direction holds before the clips swap
	},

	NextFade = {
		Drawing = "Hold",
		Firing = "Reload",
		Reloading = "Draw",
	},

	ClipKey = {
		Drawing = "draw",
		Firing = "fire",
		Reloading = "reload",
	},

	Watched = { --@ Clip key -> the `markers` entry it waits on and the state flag that marks it
		fire = { marker = "release", flag = "releaseMarked" },
		reload = { marker = "nock", flag = "nockMarked" },
	},

	DefaultAnimations = {
		draw = "Aim",
		hold = "AimIdle",
		fire = "Fire",
		reload = "ArrowEquip",
	},

	TierClips = { draw = true, reload = true },

	FallbackLength = 0.5,
	FallbackRange = 400,
	FallbackOriginHeight = 1.5,
	MinShotDistance = 1,
	MaxCatchUp = 0.3,
	SoundFreshness = 0.5, --@ Seconds old another archer's phase change may be and still play its sound
	PassShake = "ShotPass", --@ ShakeLibrary shape another's shot gives the view as it passes the player's head, harder the closer it is
	SoundCancelFade = 0.08, --@ Fade on a draw or reload sound cut short by a cancel, or the draw sound by the string's release

	Throw = {
		Tap = 0.15, --@ With ShiftLock on, seconds right click is held before the windup starts; let go sooner and it's a push or tackle
		Confirm = 1.5, --@ Seconds a thrown weapon stays hidden in the hand while the server takes it, before it counts as refused
	},

	Facing = {
		Step = "ProjectileFacing",
		Priority = Enum.RenderPriority.Camera.Value + 3,
		MinDistance = 0.05,
		Yield = { IsSliding = true }, --@ While any of these is held the aim leaves the body's facing to that movement and only pitches the arms; turning a low slide pose swings the torso into the ground
	},

	Drop = { Step = 20 }, --@ Studs between looks along the curve a weapon with `drop_aim` aims down

	Shake = { --@ Arms tiring at full draw (`Shake`), for a weapon with `hold_shake`; angles are degrees at its strongest
		Rest = 0.8, --@ Seconds of full draw before it starts
		Builds = 4.5, --@ Seconds it takes to reach its strongest
		Drift = 1, --@ Slow wandering of the arms
		Pace = 0.55, --@ How quickly they wander
		Tremble = 0.5, --@ Fine shaking on top
		Rates = Vector2.new(7.3, 10.9), --@ Shakes a second, two uneven ones together
		Swell = 1.3, --@ How quickly the fine shaking comes and goes
		Across = 0.7, --@ Share of it that goes sideways
		Follow = 12, --@ How quickly it follows a change of stance, and settles after the shot
		Still = 0.01,
		Low = { Attribute = "Sneaking", Share = 0.5 }, --@ Another archer who is crouched, which only the server's word tells
	},

	Peek = { --@ Leaning out while aiming a weapon with `lean` (`Peek`); how the body looks is `LeanComponent`'s
		Scope = "Peek",
		Keys = { Left = Enum.KeyCode.Q, Right = Enum.KeyCode.E },
		Dodge = { Key = Enum.KeyCode.Q, With = { Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D } }, --@ This key with any of these is a dodge, not a lean; the same keys as `DiveComponent/Config.Peeking`
		Off = { IsSliding = true },
		Snap = { IsRagdolled = true, InPairScene = true, IsSwimming = true, IsClimbing = true }, --@ Something else has the body: the lean is gone at once
		Pull = 13, --@ How quickly it leans out and back
		Still = 0.002,
		Room = { Height = 1, Radius = 0.8, Reach = 1, Skin = 0.1 }, --@ Looked along beside the archer; `Reach` is how far the shoulders go
		Camera = { Left = -3.4, Right = 3.2, Radius = 0.4 }, --@ Studs to the side of the archer the camera sits while leaning, past the leaned head; the shift lock's own is 2
		Send = { Interval = 0.1, Steps = 10 },
	},

	AimKey = "ProjectileAim", --@ What this component's camera holds are named
	EquipKey = "ProjectileEquipped", --@ The camera hold kept while a weapon with `equip_lock` is in hand

	Pitch = {
		ShoulderHeight = 0.5,
		DefaultMax = 60,
		DefaultRate = 14,
		Epsilon = 1e-3,
		SendInterval = 1 / 12,
		SendStep = 1.5,
		AcrossAim = "Aim", --@ `arm_pitch.axis` value that turns the arms together about the line across the aim, not each about the shoulder line
	},
}
