local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Fire: SoundTypes.Group = { --@ All from Roblox's own Pro Sound Effects library. The two loops are recorded about 15 times quieter than the rest, so they are turned up to match
	Ignite = { Ids = { 9117983605, 9117987817, 9117988143 }, Volume = 0.3, Pitch = 0.08, RollOffMaxDistance = 140 }, --@ A body catching
	Light = { Ids = { 9117987278, 9117986503 }, Volume = 0.2, PlaybackSpeed = 1.35, Pitch = 0.08, RollOffMaxDistance = 60 }, --@ An arrow catching
	Burn = { Ids = { 9112780193 }, Volume = 3.5, Looped = true, RollOffMaxDistance = 90 }, --@ On somebody burning
	Hearth = { Ids = { 9112780462 }, Volume = 2, Looped = true, RollOffMaxDistance = 55 }, --@ At a fire
	Out = { Ids = { 9119165650, 9119166435, 9119166424 }, Volume = 0.35, Pitch = 0.06, RollOffMaxDistance = 90 }, --@ Fire meeting water
}

return Fire
