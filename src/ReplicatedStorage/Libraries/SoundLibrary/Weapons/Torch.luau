--[[@
	**Torch**: the torch's swings and hits
	- **Found by:** `Weapons.Torch.Whiff` / `Weapons.Torch.Hit`
	- **Swings** are the fists' own (`Weapons.Melee.Whiff`), so a change there changes both
	- **Hits** are the Staff's, pitched up for a shorter stick; its fire is `Environment.Fire`
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Melee = require("./Melee")

local Torch: SoundTypes.Group = {
	Whiff = Melee.Whiff,
	Hit = { Ids = { 119601341112165, 131890314338340, 125160115082892, 82613512426218, 78582841799169 }, PlaybackSpeed = 1.12 },
}

return Torch
