--[[@
	**SheatheService**: shows the weapons players carry but aren't holding, on their backs and legs
	- **What shows:** a weapon in the backpack with a model in `Storage.Models.Sheathes` (`Config`), in its own tier's mesh (`WeaponModelService`)
	  - Drawing it takes it off the body; putting it away hangs it back (`Rack`). Only what changed is rebuilt
	- **Overlap is fine:** every weapon hangs in its authored place, through clothing, the quiver or each other
	- **Sharing a place** (`Stowed`): two of the same weapon, or weapons naming the same `Slot`, take turns, and the one held last shows
	- **Who:** living player bodies; morphs show none, and a dead body keeps what it wore
	- **Movement** is drawn on the wearer's own client only (`GearHandler`)
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Rack = require("@self/Rack")
local Stowed = require("@self/Stowed")

local SheatheService = Jloader.CreateService({ Name = script.Name })

local GlobalFunctions = Jloader.GlobalFunctions

local function refresh(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if not character or not humanoid or humanoid.Health <= 0 then return end
	if GlobalFunctions.CharacterService.MorphOf(character) then return end

	Stowed.Hold(player, character)
	Rack.Show(character, Stowed.Choose(player))
end

function SheatheService:Init()
	GlobalFunctions.GearService.Carried.Follow(refresh)
	Players.PlayerRemoving:Connect(Stowed.Forget)
end

return SheatheService
