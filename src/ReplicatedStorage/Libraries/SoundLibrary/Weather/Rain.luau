local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Rain: SoundTypes.Group = {
	Light = { Ids = { 1516791621 }, Volume = 0.5, Looped = true }, --@ Light rain bed (LightRainSfx), looped under Rain and Acid Rain
	Heavy = { Ids = { 137061816250912 }, Volume = 0.1, Looped = true }, --@ Heavy rain bed (HeavyRainSfx), looped under the thunderstorm
}

return Rain
