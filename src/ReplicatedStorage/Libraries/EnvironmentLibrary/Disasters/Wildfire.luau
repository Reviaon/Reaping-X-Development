--[[@
	**Wildfire**: a front of fire springs up behind whoever is farthest out in a sector and crosses it towards the middle of the arena
	- **No warning** (Jae): keeping count of the clock is the warning. The fire, its smoke and its sound all start at once
	- **Faster than a walk (16), slower than a sprint (35):** run from it, cut across to the next sector, or get into water. Running through it costs a limb or two
	- What it passes is burnt for the rest of the match: safe ground, with nothing left to hide in
	- What it looks like is `DisasterHandler/Kinds/Wildfire`; what it does is `DisasterService/Kinds/Wildfire`
]]
return {
	Warn = 0, --@ Seconds between being announced and moving
	Speed = 18, --@ Studs a second it crosses the ground at
	Last = 3.2, --@ Seconds it burns at each spot, so the front is about 58 studs deep
	Settle = 14, --@ Seconds after it stops that count as part of it: the smoke clearing
	Lead = 80, --@ Studs behind the outermost tribute in the sector it starts: about 4 seconds
	Length = NumberRange.new(300, 900), --@ Least and most studs it crosses
	Ragged = 26, --@ Studs its edge is behind itself in places
	Grain = 60, --@ Studs between those places
	Bow = 45, --@ Studs its sides trail its middle
	Dry = true, --@ Never starts in a weather that `Douses`, and one that comes on stops it
	Flee = { --@ What mobs do about it
		Before = 14, --@ Seconds from reaching them that they run
		Across = 260, --@ Studs from a side of the sector within which they make for that side, not straight away from it
	},
}
