--[[@
	**Fighting**: swings, and blows that land
	- **Up close** a blow is heard at whoever struck it
	- **From far off** (an arrow) only a player it hurt is heard, crying out where they stand; the archer isn't given away
	- **Mobs' own fights are silent,** so one pack on a player doesn't call in the next
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("../Config")
local Maker = require("../Maker")

return function(noises)
	local fight = Config.Fight
	local CombatService = Jloader.GetService("CombatService")

	CombatService.Swung:Connect(function(attacker: Model)
		local root = Maker.Root(attacker)

		if root then
			noises:Make("Swing", attacker, root.Position, fight.Swing)
		end
	end)

	CombatService.Provoked:Connect(function(attacker: Model?, victim: Model?, damage: number?)
		local striker = Maker.Root(attacker)
		if not striker then return end

		local loudness = math.lerp(fight.Blow, 1, math.clamp((damage or 0) / fight.Heavy, 0, 1))
		local struck = Maker.Root(victim)
		local body = victim and victim:FindFirstChild("HumanoidRootPart")

		if body and body:IsA("BasePart") and (striker.Position - body.Position).Magnitude <= fight.Reach then
			noises:Make("Blow", attacker, striker.Position, loudness)
		elseif struck then
			noises:Make("Blow", victim, struck.Position, loudness)
		end
	end)
end
