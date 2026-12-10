local Types = require("../Types")

return {
	Models = { ButterflyOrchid = 1, ButterflyMarigold = 1, ButterflyKingfisher = 1 }, --@ Templates under Storage.Models.Wildlife, by weight
	Animations = { Fly = "ButterflyFlying", Sit = "ButterflyIdle" }, --@ Clips under Storage.Animations.Environment.Butterfly; both looped
	ClipSpeed = NumberRange.new(0.85, 1.15), --@ Each one beats its wings at its own pace
	ClearOnly = true, --@ Only under a clear sky; any weather sends them into cover

	Group = NumberRange.new(3, 6), --@ Butterflies let go together round one spot; they flutter about it as a group
	Groups = 2, --@ Groups kept round each player
	Cap = 48, --@ Most butterflies in the server before groups stop being let go; a swarm is let go regardless
	Show = 160, --@ Studs from the camera within which a client draws them; past it they fade out there and fly on unseen

	Anchors = { WindFoliage = 3, WindGrass = 2, WindTree = 1 }, --@ CollectionService tags on the map they are let go near, by weight: flowers and bushes first, then grass, then trees
	AnchorCell = 32, --@ Studs per grid cell the tagged foliage is filed in
	AnchorSpread = 5, --@ Studs from the foliage a group is let go
	Anywhere = 0.1, --@ Share of groups let go wherever there is ground, foliage or not

	SpawnNear = 35, --@ Never let go closer than this to any player
	SpawnFar = 80, --@ Nor further than this from the player it is let go for
	SpawnTries = 6, --@ Spots tried per group
	SpawnEvery = 0.5, --@ Seconds between groups let go while players are short of them
	Recall = 120, --@ A group with nobody within this many studs of it is gone
	Fade = 0.8, --@ Seconds a client fades one in or out over

	FacingTurn = 0, --@ Degrees the model is turned so its head leads; the rigs face -Z already
	Think = 0.15, --@ Seconds between one butterfly's decisions; its flight steps every frame
	GroundHeight = 30, --@ Studs above a spot the ground ray starts
	GroundDepth = 80, --@ And how far down it looks

	Flight = {
		Speed = 6, --@ Studs a second
		Turn = 5, --@ How sharply it changes course
		Wander = 9, --@ Studs from its group's spot it drifts between spots
		Height = NumberRange.new(1.5, 5), --@ Studs over the ground it keeps to
		Climb = 9, --@ Studs above its group's spot it will fly to; ground is read from there, so it never ratchets up a slope
		Drop = 12, --@ Studs below its group's spot
		Bob = 0.45, --@ Studs of up-and-down flutter
		BobRate = 1.7, --@ Flutters a second
		Weave = 0.8, --@ Studs of side-to-side flutter
		Arrive = 1.2, --@ Studs from a spot that count as there
	},

	Perch = {
		Every = NumberRange.new(4, 10), --@ Seconds of flying between looks for somewhere to sit
		Reach = 14, --@ Studs it looks for a flower, bush, grass tuft, leaf, rock or trunk
		Climb = 15, --@ Studs above itself it will fly up to a seat in a bush or tree crown
		Ground = { "Terrains" }, --@ Map folders whose parts are the ground; it never sits there, only on what grows or stands on it
		PlayerReach = 30, --@ Studs it will cross to sit on somebody
		Players = 0.25, --@ Share of looks that try a player first
		Bark = 0.35, --@ Share of looks that try the side of a nearby trunk before the top of something
		BarkMaterials = { Wood = true, WoodPlanks = true }, --@ What counts as bark
		Sit = NumberRange.new(4, 12), --@ Seconds it sits
		Startle = 14, --@ Studs a second its seat may move before it flies off (walking keeps it, running doesn't)
		Shy = 5, --@ Studs within which anyone else running past sends it off
		LandSpeed = 3.5, --@ Studs a second it slows to for the last approach
		Slope = 0.6, --@ How flat a top must be to sit on: the up-facing share of its normal
		Lift = 0.13, --@ Studs its root sits above the surface, so the body rests on it
		GiveUp = 6, --@ Seconds it tries to reach a seat before flying on
		Spots = { --@ Where on a character it sits, in that part's own space
			{ Part = "Head", Offset = Vector3.new(0, 0.85, 0) },
			{ Part = "Torso", Offset = Vector3.new(0.75, 1.13, 0) },
			{ Part = "Torso", Offset = Vector3.new(-0.75, 1.13, 0) },
		},
	},

	Swarm = { --@ The anomaly: a cloud gathers, chases one player down, settles all over them and nibbles
		Every = NumberRange.new(90, 240), --@ Seconds between rolls for a swarm while butterflies are out
		Chance = 0.4, --@ Chance a roll starts one, on a random player in among the foliage
		Size = NumberRange.new(18, 28), --@ Butterflies in it
		From = NumberRange.new(40, 55), --@ Studs from the player the cloud gathers
		Ahead = 70, --@ Degrees either side of where the player faces it gathers, so they see it coming
		Speed = 20, --@ Studs a second it chases at: faster than a walk, slower than a sprint
		Reach = 5, --@ Studs from its spot on the player a butterfly settles in from
		Last = NumberRange.new(14, 22), --@ Seconds it lasts once it gathers
		Bite = 1, --@ Seconds between nibbles
		Damage = 0.15, --@ Health one nibble takes per butterfly sitting on the player
		MostBite = 3, --@ Most health one nibble takes, however many sit there
		Frenzy = 2.2, --@ Times faster their wings beat while they nibble
		Shake = 24, --@ Studs a second the player must move to shake them off (a sprint does, a walk doesn't)
		ShakeShare = 0.2, --@ Share of those sitting shaken off each think while the player runs
		Return = NumberRange.new(1.5, 3), --@ Seconds a shaken-off butterfly flutters before it comes back
		Swat = 0.5, --@ Share of those sitting knocked off by each swing the player makes
		Ends = { "IsSwimming" }, --@ Statuses on the player that end it at once: diving into water drowns it out
		Scatter = 30, --@ Studs they scatter when it ends
		ScatterTime = NumberRange.new(4, 7), --@ Seconds they scatter for before they're gone
		Parts = { Head = 1, Torso = 3, ["Left Arm"] = 1, ["Right Arm"] = 1, ["Left Leg"] = 1, ["Right Leg"] = 1 }, --@ Body parts they settle on, by weight; each picks a spot on that part's sides or top
	},
} :: Types.Wildlife
