--[[@
	**Prowl**: a pack with nothing to fight goes hunting instead of waiting at home
	- **One pack, one hunt:** they howl, then walk the forest in file behind a leader, silent from then on
	- **How they find people:** by scent (`MobService/World/Scent`), never by knowing where anyone is
	  - A trail they cross is followed to whoever left it; an old one at a lope, a fresh one at a walk
	  - At each stop they nose the air, and set off roughly toward the nearest fresh scent if there is one
	  - Water leaves no trail
	- **Home moves with them:** wherever they stop is the new home, never further than `range` from where they first appeared
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local prowl: MobTypes.Prowl = {
	first = { 6, 14 }, --@ Seconds after they appear before the first hunt
	rest = { 15, 30 }, --@ Seconds they lie up between hunts
	time = 90, --@ Seconds a hunt lasts; they rest at the next stop after it
	range = 340, --@ Most studs from where they first appeared they roam
	leg = { 80, 150 }, --@ Studs between stops
	turn = 65, --@ Most degrees a new leg bends from the last
	pause = { 2, 4.5 }, --@ Seconds at each stop, listening and nosing about
	howl = 3, --@ Seconds the pack waits for the howl that opens a hunt; the rest of it is silent
	speed = 12.5, --@ Studs/s; about the fastest the walk clip keeps up with
	lope = 34, --@ Studs/s along an old trail, and for one left behind
	stray = 70, --@ Studs one falls behind before the leader slows for it; at twice this the leader waits
	file = { Vector3.new(7, 0, 19), Vector3.new(-8, 0, 30), Vector3.new(5, 0, 46), Vector3.new(-5, 0, 60) }, --@ Each follower's place: studs to the right of the ground the leader walked, and behind it along that ground

	scent = {
		reach = 26, --@ Studs from a trail one of them picks it up
		fresh = 9, --@ Seconds; a trail older than this is followed at `lope`
		follow = 60, --@ Most seconds on one trail
		forget = 40, --@ Seconds after losing a trail before they take the same person's again
		air = 170, --@ Studs they catch a fresh scent on the air from, at a stop
		drift = 40, --@ Most degrees off that direction they set off
		near = 60, --@ Studs from the end of that leg they drop from a lope to a walk
	},
}

return prowl
