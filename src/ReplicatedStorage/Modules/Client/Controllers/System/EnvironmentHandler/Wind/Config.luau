local Types = require("./Types")

return {
	Least = 0.45, --@ Share of every rate below kept at the lowest detail
	Full = 14, --@ `WindSpeed` every `Rate` below is for
	Slowest = 0.55, --@ Share of a rate kept in the lightest breeze, so a calm arena still moves
	Fastest = 1.8, --@ Most a storm multiplies it by
	Folder = { "World", "Visuals" }, --@ Under Workspace; where the pooled pieces live
	Ground = { "World", "Map" }, --@ Under Workspace; what wind follows and is stopped by (with Terrain)

	Skin = 0.5, --@ Studs over and under the floor a thin patch laid on it (dirt, sand) is looked for, since those don't collide
	Shelters = 1, --@ Seconds between looks for the parts an arena's `Shelters` name, which stream in

	Open = { --@ How sheltered the camera is
		Up = 45, --@ Studs overhead a roof counts within; the Amphitheater's dome is far higher, so wind blows under it
		Tilt = 40, --@ Degrees off upright of the four side rays
		Every = 0.3, --@ Seconds between looks
		Ease = 1.1, --@ Seconds the change takes to be heard
		Slack = 8, --@ Studs from the camera something in the way is ignored, since a camera backed against a wall is inside its collision
	},

	Route = { --@ The path a sheet takes over the ground
		Step = 13, --@ Studs between the points it is laid through
		Rise = 7, --@ Studs it may climb per step; steeper than this it is stopped, as by a wall
		Drop = 4, --@ Studs it sinks at most per step past an edge, so it sails off cliffs
		Up = 12, --@ Studs above the last point the ground is looked for from
		Down = 60, --@ Studs under it the ground is looked for to
		Climb = 26, --@ Studs it may climb in all
		Fewest = 4, --@ Points a path needs to be used
	},

	Kept = { Size = 0.02, Ahead = 4, Transparency = 0.98 }, --@ A speck of every sheet image held in view, since a Beam draws a solid slab until its image has loaded: studs across, studs ahead of the camera
	Plain = { Near = 9, Far = 26, Along = 0.2, Across = 0.6 }, --@ Sheets off the ground fade out near the camera (studs) and as they blow straight at or away from it (sine of the angle), where they fan out into claws

	Gusts = { --@ Wisps of moving air, brushed faintly overhead as a gust passes; Jae found long thin curling lines "spaghetti", so these are short, broad and straight
		Color = Color3.fromRGB(238, 246, 250),
		Sheet = {
			Images = { "rbxassetid://72266867904008", "rbxassetid://89790558919646" }, --@ Wind_Gust_A and B; a Beam runs an image's height along its length, so these are drawn lying across it, which is the soft look Jae approved
			Rate = 3, --@ Tried a second, each where a gust is passing in view
			Most = 7, --@ Alive at once
			Spots = { Near = 24, Far = 95, Side = 46, Drop = 30, Tries = 8, Seen = 6 }, --@ Where its middle may be: studs from the camera, degrees either side of the view, studs over the ground that must be in sight
			Speed = 30, --@ Studs a second
			Length = NumberRange.new(24, 40), --@ Studs long
			Width = NumberRange.new(3, 5.5), --@ Studs tall
			Height = NumberRange.new(4, 18), --@ Studs over the ground it rides
			Life = NumberRange.new(1.3, 2.1),
			Closest = 14, --@ Studs from the camera no part of its path comes within, so nothing swipes across the eye
			Ends = 0.45, --@ Share of its life it takes to come and to go
			Clearest = 0.45, --@ Transparency at its strongest
			LightInfluence = 0.75, --@ Share the world's light tints it, so it is dim at night and warm at dusk
		},
	},

	Dust = { --@ Sheets skimming bare ground
		Sheet = {
			Images = { "rbxassetid://74282604967480", "rbxassetid://104406816282872" }, --@ Wind_Dust_A_Right and B_Right, stored turned on their side so a Beam draws them level
			Left = { "rbxassetid://107317947345213", "rbxassetid://81076972209920" }, --@ The same two for a camera on the left of its way, from where a Beam draws them upside down
			Rate = 5, --@ Tried a second, each where a gust is passing over bare ground in view
			Most = 9,
			Spots = { Near = 12, Far = 80, Side = 50, Drop = 30, Tries = 5, Seen = 1.5 },
			Speed = 36, --@ Studs a second, about a front's own speed so it stays with it
			Length = NumberRange.new(20, 34), --@ Studs long
			Width = NumberRange.new(2.6, 4.6), --@ Studs tall
			Height = NumberRange.new(2, 2), --@ Studs over the ground its way must be clear, so a kerb or a crack in the floor doesn't stop it
			Life = NumberRange.new(1.3, 2.1),
			Lift = 0.5, --@ Share of its height its middle rides over the ground; lower and the floor cuts it in a hard line. Left out, a sheet flies at `Height`
			Closest = 0,
			Ends = 0.3, --@ Share of its life it takes to come and to go
			Clearest = 0.25, --@ Transparency at its strongest
			LightInfluence = 1,
		},
		Pale = 0.4, --@ Share dust is lightened from the ground's colour
		Level = 0.9, --@ Upright share of the ground's normal under which it is too steep to lift from
		Attribute = "FootstepColor", --@ Color3 on a floor part that says what it looks like, as the footsteps use
		Unread = Color3.fromRGB(212, 200, 178), --@ Colour over a floor whose texture carries its colour and has no `Attribute`; a script can't read a texture
		Skip = { --@ Ground nothing lifts from, by material, where the part's colour is its own
			[Enum.Material.Grass] = true,
			[Enum.Material.LeafyGrass] = true,
			[Enum.Material.Wood] = true,
			[Enum.Material.WoodPlanks] = true,
			[Enum.Material.Carpet] = true,
			[Enum.Material.Fabric] = true,
			[Enum.Material.Glass] = true,
			[Enum.Material.Metal] = true,
			[Enum.Material.Mud] = true,
			[Enum.Material.Rock] = true,
			[Enum.Material.Water] = true,
		},
	},

	Dirt = { --@ Dust a gust lifts off loose ground: a patch gives off a short breath of it where it lies, then it drifts and fades. The patch never moves (Jae could see a moving source), and nothing is a drawn sheet
		Loose = { [Enum.Material.Sand] = true, [Enum.Material.Ground] = true }, --@ Ground that gives it, by material; `Dust` leaves these alone
		Rate = 7, --@ Tried a second, each where a gust is passing over it in view
		Most = 5, --@ Lifting at once
		Spots = { Near = 10, Far = 50, Side = 50, Drop = 30, Tries = 12, Seen = 1 },
		Patch = Vector3.new(4.5, 0.2, 6), --@ Studs of ground it lifts off, long side downwind; wide enough that no single source shows
		Life = NumberRange.new(0.35, 0.7), --@ Seconds it lifts for
		Height = 0.4, --@ Studs over the ground
		Linger = 2.6, --@ Seconds its last puffs are left to fade before it is used again; over the longest `Life` of a puff
		Dry = Color3.fromRGB(255, 222, 184), --@ What the ground's colour is mixed with; dust in the air must be paler than its floor to be seen, and warm, or it reads as grey smudges
		Tan = 0.9, --@ Share of that mix; it sets the hue, the floor sets how bright
		Lift = 1.6, --@ Times brighter than its floor; one fixed brightness glowed like fire on the City's dark dirt
		Least = 0.6, --@ Never dimmer than this with the sun on it; it also pales as it dims, since the grading turns dark tan orange
		Puff = {
			Texture = "rbxassetid://12131483712", --@ 4x4 sheet: soft smoke, from the footsteps and the campfire
			Frames = 4, --@ Sheet frames a second; slow, so a puff fades before the sheet's last frames, which are thin squiggles
			Rate = 34, --@ A second while it lifts
			Size = NumberRange.new(1.5, 6), --@ Studs across, from first to last
			Life = NumberRange.new(1.3, 2.4),
			Swell = 0.2, --@ Share of its life it takes to come; the rest is the fade
			Clearest = 0.45, --@ Transparency at its strongest
		},
		Rise = NumberRange.new(1.5, 4), --@ Studs a second a puff leaves the ground at
		Spread = 35, --@ Degrees off upright
		Drag = 0.8, --@ How soon a puff takes the wind's own speed (`GlobalWind`); low, so it lifts first and drifts after
		LightInfluence = 0.4, --@ Share the world's light tints it; much more and the Forest's yellow-green light turns it olive
		Shade = 0.6, --@ Share of its brightness kept where the sun does not reach, by night or in shadow, since `LightInfluence` leaves most of it unlit; lower is darker than the sand, higher glows
		Shadow = 150, --@ Studs toward the sun looked for something in its way
		Grass = 3, --@ Studs from a patch standing grass keeps it down
	},

	Carried = { --@ Loose bits, whatever their kind (`EnvironmentLibrary/Carried`)
		Adrift = 0.75, --@ Share of an arena's `Adrift` kinds that blow in from anywhere outdoors, the rest off their tagged parts
		Spots = { Near = 8, Far = 75, Side = 55, Drop = 20, Tries = 14, Seen = 2 },
		Kicked = { Near = 9, Far = 48, Side = 50, Drop = 20, Tries = 14, Seen = 2 }, --@ The same for bits kicked up off the `Ground`, which are too small to see farther out
		Tuft = 3, --@ Studs around the spot a tuft counts as standing on it
		Level = NumberRange.new(-20, 45), --@ Studs under and over the camera a plant or litter is looked for, so crowns overhead shed too
		Check = 0.25, --@ Seconds between looks for the ground and walls ahead
		Thickness = 0.05,
	},

	Air = { --@ The sound of it
		Every = 0.2, --@ Seconds between volume changes; each eases over the gap
		Full = 0.6, --@ `WindPower` the volumes below are for; a storm goes over
		Indoors = 0.3, --@ Share of the volume kept under a roof
		Beds = { --@ Looped layers by name: volume in a lull and in the heart of a gust, and how much faster the gust plays it
			Breeze = { Sound = "Environment.Wind.Breeze", Calm = 0.16, Gust = 0.32, Pitch = 0.05 },
			Gust = { Sound = "Environment.Wind.Gust", Calm = 0, Gust = 0.9, Pitch = 0.12 },
		},
	},
} :: Types.Config
