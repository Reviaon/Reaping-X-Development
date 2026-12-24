--[[@
	**Bend**: the wolf's spine curving into a turn, and its head turning by itself (`MobPoseHandler`)
	- **`turn`** is a bone's share of the curve. The tail's is negative: it trails round behind
	- **`look`** is a bone's share of the way to what it looks at (`MobService/Body/Gaze`)
	- **`low`** is the degrees a bone drops while it stalks (`Creep`): neck down, head back up, so its eyes stay on you
	- **The front legs** hang off `TorsoControl`, so the bones past it take little at the chest and most at the neck
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local bend: MobTypes.Bend = {
	bones = {
		{ name = "TorsoControl", turn = 0.3 },
		{ name = "Spine2", turn = 0.15, look = 0.08 },
		{ name = "Spine3", turn = 0.25, look = 0.22, low = -12 },
		{ name = "Neck", turn = 0.2, look = 0.35, low = -20 },
		{ name = "Head", turn = 0.1, look = 0.3, low = 27 },
		{ name = "Bone7", turn = -0.4 },
		{ name = "Tail2", turn = -0.2 },
		{ name = "Tail3", turn = -0.2 },
		{ name = "Tail4", turn = -0.2 },
		{ name = "Tail5", turn = -0.2 },
		{ name = "Tail6", turn = -0.15 },
	},
	curve = 24, --@ Degrees of curve for each radian a second it turns
	most = 34, --@ Most degrees of curve
	look = 66, --@ Most degrees its head turns from its hips, curve and all
	up = 42, --@ Most degrees its head lifts, to look up at someone
	down = 28, --@ Most degrees it drops
	neck = "Spine3", --@ Bone the head and neck swing from; what is past it is kept out of walls
	girth = 0.9, --@ Studs: how thick the head is, for the same
	glance = { --@ Looking round while it stands
		time = { 0.9, 2.6 }, --@ Seconds each way
		angle = 62, --@ Most degrees to either side
		ahead = 0.35, --@ Chance the next look is straight ahead
	},
}

return bend
