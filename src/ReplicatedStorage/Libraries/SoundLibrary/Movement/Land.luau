--[[@
	**Land**: coming down from a height
	- **`Heavy`:** a fall that hurts, landed on the feet; cued on the landing's clip (`AnimationVisualsHandler/Config.Sounds`)
	- **`Limp`:** a ragdolled body hitting the ground (`FallHandler`)
	- Roblox's own Pro Sound Effects library. Each starts just before its thud
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Land: SoundTypes.Group = {
	Heavy = { --@ Body Fall Dirt 1 and 4, Body Fall 1
		Ids = { 9113469691, 9113469796, 9113469292 },
		Trim = { [9113469691] = 0.5, [9113469796] = 1.15, [9113469292] = 0.29 },
		Volume = 0.35,
		Pitch = 0.06,
	},
	Limp = { --@ Body Fall Heavy, Body Fall Thud
		Ids = { 9113470178, 9113480915 },
		Trim = { [9113470178] = 0.09, [9113480915] = 0.08 },
		Volume = 0.7,
		Pitch = 0.06,
	},
}

return Land
