local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Fire: SoundTypes.Group = { --@ All from Roblox's own Pro Sound Effects library but `Roar`. The two loops are recorded about 15 times quieter than the rest, so they are turned up to match
	Ignite = { Ids = { 9117983605, 9117987817, 9117988143 }, Volume = 0.3, Pitch = 0.08, RollOffMaxDistance = 140 }, --@ A body catching
	Light = { Ids = { 9117987278, 9117986503 }, Volume = 0.2, PlaybackSpeed = 1.35, Pitch = 0.08, RollOffMaxDistance = 60 }, --@ An arrow catching
	Burn = { Ids = { 9112780193 }, Volume = 3.5, Looped = true, RollOffMaxDistance = 90 }, --@ On somebody burning
	Hearth = { Ids = { 9112780462 }, Volume = 2, Looped = true, RollOffMaxDistance = 55 }, --@ At a fire
	Start = { Ids = { 9125934698 }, Volume = 1.8, PlaybackSpeed = 0.8, RollOffMinDistance = 35, RollOffMaxDistance = 520 }, --@ A wildfire starting (Shock Wave Roaring Flame), once, into `Roar`
	Roar = { Ids = { 74669836380855 }, Volume = 0.75, Looped = true, Region = NumberRange.new(0.43, 4.13), RollOffMinDistance = 35, RollOffMaxDistance = 520 }, --@ And burning. Placeholder: Gon's scissors charge, the group's own copy, looped between two moments that match
	Crackle = { Ids = { 9112780193 }, Volume = 7, PlaybackSpeed = 0.75, Looped = true, RollOffMinDistance = 20, RollOffMaxDistance = 220 }, --@ Over it, closer in: `Burn`, slowed until it is huge
	Out = { Ids = { 9119165650, 9119166435, 9119166424 }, Volume = 0.35, Pitch = 0.06, RollOffMaxDistance = 90 }, --@ Fire meeting water
}

return Fire
