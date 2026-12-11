--[[@
	**Gnaw**: the pack huddles round a player left ragdolled for a while and chews on them
	- **When:** its target is ragdolled with at least `remaining` seconds left, not held in a scene or flying from a throw
	- **Huddle:** up to `gnawers` packmates close in, each to its own spot round the body, and loop `animation`
	  - Each claims the free spot nearest its bearing, at least `gap` degrees from every other gnawer's, and keeps it, so two from the same side never fight over one spot
	  - It faces the body for the last stretch in, so it sidles into place
	  - Each loop's `marker` chips `damage` off the victim; no limb is ever taken
	- **Scatter:** the moment the victim gets up, each gnawer, in turn (`stagger` per packmate ahead, plus a rolled `delay`), hops off on its own heading at least `apart` degrees from its packmates' (its `dash` clip and speed), still facing them, then comes back in facing them: to its spot in the ring if packmates are on the same player, or round to a new side if it's alone. It runs only when its spot lies toward the victim, and walks (strafing or backing) otherwise, then holds a rolled `settle` before fighting on
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local gnaw: MobTypes.Gnaw = {
	animation = "Eat", --@ Looped
	visual = "Eat", --@ WolfVisuals timeline per loop
	marker = "RemoveLimb", --@ The bite frame of EatingLoop
	damage = 4, --@ Per bite, per wolf
	remaining = 1.5, --@ Least seconds of ragdoll left to commit to a huddle
	distance = 10, --@ Studs from its root to the torso; the snout reaches the body
	gnawers = 4, --@ Most wolves on one body
	gap = 70, --@ Least degrees round the body between two gnawers' spots; each claims the free spot nearest where it stands
	speed = "run_speed",
	scatter = {
		run = { 18, 30 }, --@ Studs it bolts, rolled per wolf
		spread = 100, --@ Degrees either side of straight away from the body its heading is rolled within
		reposition_arc = { 40, 110 }, --@ Alone: degrees round the player it swings before coming back in
		delay = { 0, 0.2 }, --@ Seconds it holds facing the player before hopping off, rolled per wolf, on top of `stagger`
		stagger = 0.2, --@ Extra seconds it waits for each packmate that queued its scatter first, so the pack never moves as one
		apart = 60, --@ Degrees its heading keeps from any packmate's hop in the last 2 s
		settle = { 0.25, 1.1 }, --@ Seconds it holds its spot facing the player before the fight carries on, rolled per wolf
	},
}

return gnaw
