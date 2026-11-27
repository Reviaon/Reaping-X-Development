--[[@
	**Footsteps**: a big animal's steps are felt as well as seen
	- **Who feels it:** players within `range`; the shake fades with distance and is gone at the edge
	- **Sound:** a gait's `sound` plays from the wolf on every strike, for each wolf in range
	  - Walk, strafes and backing off share `Mobs.Wolf.Walk`; the gallop and dashes share `Mobs.Wolf.Run`
	- **Gaits:** one entry per locomotion key in `animations`; each names the shares of its clip where paws strike and the shape it shakes
	- **Run:** the gallop lands its paws in pairs, one beat per pair; **Walk** and its strafes: the diagonal pairs strike together, a lighter shape; **dashes:** one landing on all four
	- **Measured:** each `at` is where a paw (`Fingers3` front, `BackToes3` hind) drops onto its lowest quarter in the clip, pairs averaged
	- **Where it runs:** each client times it from the wolf's own tracks (`StepShakeHandler`), so nothing is sent over the network
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local footsteps: MobTypes.Footsteps = {
	gaits = {
		Run = {
			at = { 0.06, 0.31 }, --@ Front pair, hind pair (M1s_Run)
			shake = "WolfStep", --@ ShakeLibrary shape
			sound = "Mobs.Wolf.Run", --@ SoundLibrary path played from the wolf on each strike
		},

		Walk = {
			at = { 0.44, 0.94 }, --@ Each diagonal pair (M1s_Walk)
			shake = "WolfWalkStep",
			sound = "Mobs.Wolf.Walk",
		},

		WalkLeft = {
			at = { 0.37, 0.88 }, --@ Each diagonal pair (M1s_WalkL)
			shake = "WolfWalkStep",
			sound = "Mobs.Wolf.Walk",
		},

		WalkRight = {
			at = { 0.4, 0.89 }, --@ Each diagonal pair (M1s_WalkR)
			shake = "WolfWalkStep",
			sound = "Mobs.Wolf.Walk",
		},

		WalkBack = {
			at = { 0.09, 0.59 }, --@ Each diagonal pair, front paw ~0.15 s before the hind (M1s_WalkB)
			shake = "WolfWalkStep",
			sound = "Mobs.Wolf.Walk",
		},

		DashLeft = {
			at = { 0.58 }, --@ All four paws land together (M1s_DashL)
			shake = "WolfStep",
			sound = "Mobs.Wolf.Run",
		},

		DashRight = {
			at = { 0.58 }, --@ M1s_DashR
			shake = "WolfStep",
			sound = "Mobs.Wolf.Run",
		},

		DashBack = {
			at = { 0.52 }, --@ M1s_DashB
			shake = "WolfStep",
			sound = "Mobs.Wolf.Run",
		},
	},

	range = 60, --@ Studs from the wolf a player still feels a step
	min_weight = 0.5, --@ A gait's track counts only above this blend weight, so a walk easing into a run gives one gait's steps
}

return footsteps
