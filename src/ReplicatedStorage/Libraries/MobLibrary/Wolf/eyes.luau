--[[@
	**Eyes**: the wolf's eyes catching the light at night while it looks your way (`MobPoseHandler/Eyes`)
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local eyes: MobTypes.Eyes = {
	part = "eyes_low", --@ Mesh of both eyes
	bone = "Head", --@ Bone they turn with
	shine = Color3.fromRGB(176, 168, 104), --@ Dull gold; brighter blooms into a glow
}

return eyes
