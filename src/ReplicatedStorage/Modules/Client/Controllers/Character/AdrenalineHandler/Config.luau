return {
	Sound = "Player.AdrenalineHeartbeat", --@ SoundService path of the looped beat (Storage.Sounds.Player, place-only); its authored Volume and PlaybackSpeed are the base the levels below multiply
	Interval = 0.1, --@ Seconds between danger checks; the volume and speed glide over each one

	Live = { "World", "Live" }, --@ Under Workspace; where mobs are looked for
	MobAttribute = "Mob", --@ MobLibrary name the server puts on every mob model
	TargetAttribute = "MobTarget", --@ Set by the server on a mob to its target's ProfileId (or name); cleared when it lets go
	IdAttribute = "ProfileId", --@ The character attribute a target is named by
	DefaultTree = "Hunter", --@ Brain a MobLibrary entry without `tree` runs
	CalmTrees = { Prey = true, Alarm = true }, --@ Brains that never count as danger (rabbits, mockingjays)

	Near = 10, --@ Studs at which a threat counts in full
	Far = { --@ Studs at which a threat stops counting at all
		Hunting = 70, --@ A mob whose target is this player
		Unaware = 30, --@ A hostile mob that isn't after this player
	},
	UnawareShare = 0.35, --@ How much a hostile mob that isn't after this player counts, even up close

	HurtStart = 0.2, --@ Share of health lost before being hurt adds to the danger
	HurtShare = 0.85, --@ How much losing all health past HurtStart counts on its own

	On = 0.06, --@ Danger level the heartbeat starts at
	Off = 0.03, --@ Danger level it fades away under
	Rise = 2.5, --@ How quickly the level climbs toward the danger; higher is sooner
	Fall = 0.5, --@ How quickly it settles once the danger passes; lower lingers
	StopFade = 1.5, --@ Seconds the beat fades out over once it stops, or on death

	Gain = { --@ Times the authored volume, from the first beat to full danger
		Quiet = 0.3,
		Loud = 1,
	},
	Speed = { --@ Times the authored playback speed, from the first beat to full danger
		Calm = 1,
		Racing = 2.2,
	},
}
