--[[@
	**Turning**: how a wolf turns while it travels (`MobService/Body/Movement/Travel`); a fight still turns it at `turn_speed`
	- **It walks round its turns** and never spins on the spot
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local turning: MobTypes.Turning = {
	radius = 9, --@ Studs: the tightest circle it walks; about its own length across
	tight = 0.55, --@ Share of that for a goal right beside it, so it doesn't circle one
	most = 1.7, --@ Most radians a second it swings round, however fast it runs
	swing = 3.2, --@ Radians a second, per second, a turn builds up and dies away at
	ease = 2.2, --@ How early it straightens out of a turn; higher is later and sharper
	slow = 0.55, --@ Share of its speed it keeps in the sharpest turn
	yield = 0.4, --@ Share of the usual shove from packmates it gives way to, so they don't jostle each other off line
}

return turning
