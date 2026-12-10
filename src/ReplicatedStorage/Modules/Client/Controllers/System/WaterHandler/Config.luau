local Types = require("./Types")

return {
	Tag = "Water", --@ CollectionService tag on water surfaces; every Texture under one scrolls
	Folder = { "World", "Visuals" }, --@ Under Workspace; where foam is hosted
	Layers = { --@ Studs a second each texture layer scrolls, as { U, V }, by its image; the layers go different ways so they slide across one another
		["rbxassetid://10023784358"] = { 1, 0.4 },
		["rbxassetid://10024759135"] = { -1.6, 1 },
	},
	Default = { 1, 0 }, --@ Scroll for a texture whose image isn't in `Layers`; { 0, 0 } stands still
	Wobble = 0.1, --@ Share of its speed a layer's scroll wanders by, on noise so it eases rather than jitters
	WobbleSpeed = 0.08, --@ How quickly that wander moves

	Foam = { --@ A line of foam laid round whatever stands in the water (banks, rocks, trunks), swelling along its length
		Reach = 110, --@ Studs from the player within which foam is laid
		Slack = 15, --@ Studs past `Reach` before a line is taken away, so one at the edge doesn't flicker
		Least = 0.4, --@ Share of `Reach` and `MaxBeams` kept at the lowest detail
		Scan = 0.5, --@ Seconds between looks for objects that have come into reach
		Builds = 10, --@ Objects laid per look at most, nearest first
		Rays = 400, --@ Rays one look may cast tracing outlines, so laying never spikes a frame
		Retry = 8, --@ Seconds before an object that got no foam is tried again (its mesh may not have streamed in)
		MaxObjects = 150, --@ Objects with foam out at once at most
		MaxBeams = 600, --@ Pieces of foam out at once at most; the real budget, since every piece costs drawing
		MaxFound = 500, --@ Parts one look may be handed
		Relay = 0.35, --@ Share of the reach the player moves before a bank only partly laid is laid again
		MinSurface = 20, --@ Studs across a water part's top must be, both ways, to carry foam
		Level = 0.98, --@ How near upright a water part's top must face; 1 is dead level
		MinSpan = 0.75, --@ Studs across the smallest object that gets foam
		MaxSpan = 4000, --@ Studs across the largest; lower it to leave the banks bare
		Hidden = 0.9, --@ Transparency at or past which a part is taken as unseen and skipped
		Solid = true, --@ Skips parts with collision off (grass, leaves)
		Depth = 1.2, --@ Studs thick the look at the surface is
		Probe = 0.05, --@ Studs above the water an outline is read at
		SegmentLength = 2.5, --@ Studs of outline per piece round a shape that isn't a block
		MinSegments = 6, --@ Fewest pieces round such a shape
		MaxSegments = 96, --@ Most pieces round such a shape; past this a big bank's points spread out and stretches go bare
		MaxGap = 7, --@ Studs between two outline points on such a shape past which no foam joins them, so no line cuts across open water
		EdgeLength = 4, --@ Studs of a block's edge cut into one point
		MergeLength = 16, --@ Studs of a straight edge one piece may cover
		Width = 0.6, --@ Studs wide the line is at rest
		Inset = 0.1, --@ Studs of that width tucked under the object
		Lift = 0.1, --@ Studs the line sits above the water
		Tilt = 35, --@ Degrees the line's outer edge is raised off the water, so it still reads from a low camera instead of thinning to nothing
		Front = 0.5, --@ Studs the line is drawn toward the camera (`Beam.ZOffset`), so the water's textures can't draw over it at a low angle
		Cover = 4, --@ Studs above a foam point looked through for anything solid lying over it (a bank's terrace); covered points get no foam
		Color = Color3.fromRGB(202, 203, 209), --@ Foam colour
		Transparency = 0, --@ Foam transparency
		LightInfluence = 0.5, --@ 1 is lit like the world; 0 keeps its colour at night
		Swell = 0.4, --@ Share of its width the line swells by either side of rest; 0 stands still
		Period = 2.6, --@ Seconds for one swell and back
		Wave = 24, --@ Studs along the line from one swell to the next
		Rate = 12, --@ Times a second each object's widths are written, spread across frames
		SwellReach = 60, --@ Studs from the player within which lines swell; further out they hold still, where the swell can't be seen
	},
} :: Types.Config
