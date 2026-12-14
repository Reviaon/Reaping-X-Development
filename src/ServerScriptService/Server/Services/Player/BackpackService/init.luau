--[[@
	**BackpackService**: every tribute in the arena wears a backpack, and drops it where they die
	- **Worn** (`Wear`): on entering the arena (`TributeService.Entered`) the `Default` bag is hung on the torso through `GearService`, exactly as it sits on Jae's example rig (`Storage.Models.Backpacks`); leaving the arena takes it off
	- **Dropped** (`Drop`): on a tribute's death (`TributeService.Died`) it is unwelded and thrown back off the body to fall and lie by it, a server-owned physical model in `World.Visuals` tagged `DroppedBackpack`, with its owner, arena and drop time as attributes
	- **Looting comes later:** an interaction on the dropped bag opening a list of what is in it, with "loot all" and taking single items (likely a `PickupService` kind); nothing goes in a bag yet
]]

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Drop = require("@self/Drop")
local Wear = require("@self/Wear")

local BackpackService = Jloader.CreateService({ Name = script.Name })

local function body(character: Model): boolean
	local gear = Jloader.GlobalFunctions.GearService.Config

	for _, name in gear.BodyLimbs do
		if not character:WaitForChild(name, gear.BodyTimeout) then return false end
	end

	return true
end

function BackpackService:Wear(character: Model, name: string?): boolean
	return Wear.Put(character, name or Config.Default)
end

function BackpackService:Remove(character: Model)
	Wear.Remove(character)
end

function BackpackService:Drop(player: Player, character: Model, arena: string?): Model?
	return Drop.Off(player, character, arena)
end

function BackpackService:Load()
	local tributes = Jloader.GetService("TributeService")

	tributes.Entered:Connect(function(player: Player, _arena: string, character: Model?)
		if not character then return end

		task.spawn(function()
			local humanoid = character:FindFirstChildOfClass("Humanoid")

			if body(character) and player.Character == character and humanoid and humanoid.Health > 0 then
				self:Wear(character)
			end
		end)
	end)

	tributes.Left:Connect(function(_player: Player, character: Model?)
		if character then
			self:Remove(character)
		end
	end)

	tributes.Died:Connect(function(player: Player, arena: string)
		local character = player.Character

		if character then
			self:Drop(player, character, arena)
		end
	end)

end

return BackpackService
