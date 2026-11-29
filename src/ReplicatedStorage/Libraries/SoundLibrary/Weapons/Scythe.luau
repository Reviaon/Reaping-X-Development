--[[@
	**Scythe**: the Scythe's swings and hits
	- **Found by:** `Weapons.Scythe.Whiff` / `Weapons.Scythe.Hit`
	- **By attack:** each of the 4 attacks plays the whiff and hit with its number
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Scythe: SoundTypes.Group = {
	Whiff = { Ids = { 77559965449682, 77559707351005, 95950411535021, 113755876122721 }, Volume = 0.4 }, --@ Scythe whiff 1–4
	Hit = { Ids = { 139500337671057, 88847469333454, 93280239057334, 72487656374315 } }, --@ Scythe hit 1–4
}

return Scythe
