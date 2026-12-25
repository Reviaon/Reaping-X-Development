local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")

local Types = require("./Types")

return {
	Animation = "DiveForward", --@ Under Storage.Animations; the dodge's forward dive stands in until a roll clip exists (it is a full forward roll)
	Status = "IsLandRolling", --@ Held once a roll is due and through it; LandComponent skips its landing under it
	RotateStatus = "NoRotate", --@ Held under `FacingSource` through the roll (and a swim land leap's flight), so shift lock can't turn the body
	FacingSource = "LandRoll",
	AlignName = "@land_roll_facing", --@ Rigid AlignOrientation held through the roll; the torso rolling over the ground turned the body up to 27° in one physics step
	StepName = "LandRoll", --@ Render step the roll is driven from, after the swim lean
	StartAt = 0.06, --@ Seconds into the clip it starts (the dodge's own start)
	Speed = 1.3, --@ The dodge's clip speed
	Priority = Enum.AnimationPriority.Action4,
	Fade = 0.05,
	EndFade = 0.2,
	MinAirtime = 0.1, --@ Seconds after take-off before ground counts as the touchdown
	MinSpeed = 14, --@ Least studs a second the roll starts at
	ExitSpeed = 12, --@ Studs a second it eases to by the end, where the walk or sprint takes over
	MaxTime = 0.9, --@ Most seconds it drives the body, however long the clip
	Fallback = 0.6, --@ Seconds when the clip has no length yet
	TurnSpeed = 2, --@ Studs a second of level travel under which the facing keeps the heading instead of following the path
	ForcePerMass = 40000,
	ImpulsePriority = 2, --@ The dodge's; a knockback outranks it
	ArmTime = 3, --@ Seconds a swim land leap waits to touch down before it gives up
	Room = { --@ Floor checked ahead of the roll every frame; where it drops away the roll brakes and finishes in place instead of carrying off the edge
		Look = 10, --@ Studs ahead the floor is followed
		Step = 1, --@ Studs between floor probes
		Drop = 2.5, --@ Studs the floor may fall from one probe to the next before it counts as an edge (a slope still carries)
		Rise = 3, --@ Studs above the root each probe starts, so a step up still finds the floor
		Margin = 1.5, --@ Studs short of the edge the root stops
		Brake = 0.3, --@ Seconds of travel the room left must cover; less room, slower roll
		Ignore = { "Live", "Visuals" }, --@ Folders under Workspace.World the probes pass through
	},
	Refused = { IsRagdolled = true, InPairScene = true, IsSwimming = true, IsClimbing = true, IsStunned = true }, --@ Any of these stops a roll or a wait for one
	Catch = { --@ A sprint jump, or a sprint off an edge, that falls far or stays up long catches the landing with the roll
		Jumped = "IsRunJumping", --@ RunJumpComponent's armed status marks a sprint jump
		Ran = "IsSprinting", --@ and this a sprint that ran out of ground
		Height = FallLibrary.Safe, --@ Studs fallen from the highest point: the drop that starts to hurt anyone who doesn't roll
		Most = FallLibrary.Limp, --@ and the drop nobody rolls out of; from here the body goes limp
		Airtime = 1.1, --@ Seconds in the air; one on level ground lasts about 0.85
		MaxWatch = 6, --@ Seconds a fall is watched before it's dropped
	},
} :: Types.Config
