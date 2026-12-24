local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Wind: SoundTypes.Group = {
	Breeze = { Ids = { 117671831711188 }, Volume = 0.3, Looped = true }, --@ Low open-field wind (FieldWInd_LowPitch); `Wind.Config.Air` sets its volume live
	Gust = { Ids = { 133695413052572 }, Volume = 0.5, Looped = true }, --@ Wind through pines (pine forest wind loop), swelling as a gust passes
}

return Wind
