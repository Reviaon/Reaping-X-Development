local Types = require("./Types")

return {
	Joint = "RootJoint",

	Cruise = { Forward = math.rad(9), Back = math.rad(5), Side = math.rad(6) }, --@ Held into the way the body is going, full at `FullSpeed`
	Push = { Forward = math.rad(6), Back = math.rad(11), Side = math.rad(9) }, --@ Added while it speeds up, brakes or bends its path, full at `FullAccel`
	Limit = { Forward = math.rad(14), Back = math.rad(9), Side = math.rad(12) }, --@ The most the two reach together

	FullSpeed = 35,
	FullAccel = 200,
	AccelRate = 16, --@ How quickly the measured push is followed; lower is smoother

	Frequency = 2.6, --@ Swings a second of the spring the body settles on
	Damper = 0.72, --@ Under 1 it rocks once past the mark and settles, which is what sells a hard stop
	TurnRate = 11, --@ How quickly the body turns to a diagonal

	TeleportDistance = 20,
	RestEpsilon = math.rad(0.05),

	UprightStatuses = { "IsStunned", "IsRagdolled", "IsDiving", "IsSwimming", "IsClimbing" },
	OwnerAttribute = "RootJointOwner", --@ Set by whatever has taken the root joint (the swim); Lean stands aside while it's there
	UprightDuringImpulse = true,

	Peek = { --@ Leaning out while aiming (`Peek`), at its fullest
		Scope = "Peek", --@ Controller scope whose `Share` says how far this player leans
		Attribute = "ProjectileLean", --@ The same for others, from the server
		Hips = { "Left Hip", "Right Hip" },
		Pivot = Vector3.new(0, -1, 0), --@ In the torso: the waist it tips over at
		Tilt = math.rad(24),
		Sink = 0.2, --@ Studs the torso drops, which keeps it from lifting off the far leg
		Rate = 13, --@ How quickly another player's lean is followed
		Still = 0.01,
		Snap = { "IsRagdolled", "InPairScene", "IsClimbing", "IsSwimming" }, --@ Something else has the body: the lean is gone at once
	},

	Others = { --@ Everyone else's lean, worked out here from how they move; nothing is sent
		Range = 70, --@ Studs from the camera
		LeastRange = 0.4, --@ Share of that kept at the lowest Detail scale
		Rescan = 0.5, --@ Seconds between looks for who is near
		Least = 2, --@ Studs/s they must move
		Most = 45, --@ Over this they are dashing or thrown, and stay upright
		TurnUnder = 16, --@ Studs/s under which they are walking and turn to a diagonal; a sprint already faces its way
		Upright = { "IsRagdolled", "InPairScene", "IsStunned", "IsClimbing" },
	},
} :: Types.Config
