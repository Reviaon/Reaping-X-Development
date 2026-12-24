return {
	Attribute = "MobLook", --@ Where the server says it looks (`MobService/Body/Gaze`): world yaw and lift in degrees, and a mark from `Marks`; none is straight ahead
	Marks = { Low = 1, Growl = 2, LowGrowl = 3 }, --@ Head low as it stalks, growling, and both
	Mob = "Mob", --@ Model attribute holding its MobLibrary name
	Folder = "bend", --@ MobLibrary child holding what bends and how much

	Near = 90, --@ Studs from the camera within which slopes are read more often and heads avoid walls
	Range = 160, --@ Studs from the camera that mobs are posed within
	LeastRange = 0.45, --@ Share of Range kept at the lowest Detail scale
	Find = 0.5, --@ Seconds between looks for mobs that appeared
	Watch = 0.12, --@ Seconds between checks for an attack, a howl or another clip that owns the whole body

	Turn = 7, --@ How quickly the turning speed is read; lower is smoother
	Curve = 5, --@ How quickly the spine curves in and out
	Look = 5.5, --@ How quickly the head comes round
	Fade = 7, --@ How quickly it all eases out under another clip, and back

	Tilt = 5, --@ How quickly the head lifts and drops
	Low = 2.2, --@ How quickly it sinks into its stalk and comes up out of it
	Level = 0.7, --@ Share of a slope's pitch the head takes back out, so it looks where it goes and not into the hill

	Slope = { --@ Leaning with the ground
		Near = 0.06, --@ Seconds between readings within `Near`, while it moves
		Far = 0.15, --@ The same past it
		Moved = 0.25, --@ Studs it moves before the ground is read again
		Turned = math.cos(math.rad(3)), --@ The same for turning
		Rate = 9, --@ How quickly it leans
		Speed = 10, --@ How quickly its speed is read, from how it is seen to move
		Lead = 4, --@ Most studs ahead the ground is read, so the lean is there by the time the feet are
		Air = 4, --@ How quickly it levels out in the air
	},

	Growl = {
		In = 0.5, --@ Seconds it fades in over
		Fade = 0.25, --@ Seconds it is cut off over
		Again = 2.5, --@ Fewest seconds between two from one mob
	},

	Eyes = { --@ Eyeshine in the dark
		Folder = "eyes", --@ MobLibrary child naming the part and its colour
		Dusk = { -0.02, 0.18 }, --@ How far the sun is under the horizon as it starts and as it is full
		Away = { 14, 34 }, --@ Studs from the camera it starts at and is full from
		Facing = { 0.55, 0.85 }, --@ How squarely the head must face the camera, the same way
		Rate = 9, --@ How quickly it comes and goes
	},

	Avoid = { --@ Turning the head aside from walls and trees
		Nose = "MobNose", --@ Model attribute: studs from the root to the tip of its nose, measured by the server
		Every = 0.08, --@ Seconds between looks
		Hold = 0.25, --@ Seconds it stays turned aside after the way is clear, so it doesn't flicker
		Early = 0.2, --@ Seconds ahead at its speed that it starts turning aside
		Margin = 0.8, --@ Studs kept between the nose and the wall
		Step = 14, --@ Degrees between the ways it tries
		Ahead = 4, --@ Studs past its nose it feels for ground rising
		Rise = 0.35, --@ Studs the ground under its nose must rise before the head comes up for it
		Most = 42, --@ Most degrees it comes up for that
		Walkable = 0.6, --@ A face that points up at least this much is a slope, not a wall
		Rate = 10, --@ How quickly the head turns aside
	},

	Off = { IsRagdolled = true, BoneRagdolled = true }, --@ While any of these holds, the clip is left alone
}
