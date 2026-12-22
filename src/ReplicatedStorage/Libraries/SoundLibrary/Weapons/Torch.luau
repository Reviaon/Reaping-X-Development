--[[@
	**Torch**: the torch's swings and hits
	- **Found by:** `Weapons.Torch.Whiff` / `Weapons.Torch.Hit`
	- The Staff's, pitched up for a shorter stick; its fire is `Environment.Fire`
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Torch: SoundTypes.Group = {
	Whiff = { Ids = { 75583366070580, 105262310313618, 123033746334881, 97934187353323 }, Volume = 0.35, PlaybackSpeed = 1.15 },
	Hit = { Ids = { 119601341112165, 131890314338340, 125160115082892, 82613512426218, 78582841799169 }, PlaybackSpeed = 1.12 },
}

return Torch
