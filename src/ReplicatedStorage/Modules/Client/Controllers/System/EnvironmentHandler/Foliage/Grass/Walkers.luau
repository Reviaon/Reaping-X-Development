local Players = game:GetService("Players")

local Config = require("../../Config")
local Types = require("../../Types")
local Treaders = require("./Treaders")

local Walkers = {}

local list: { Types.Walker } = {}

function Walkers.Gather(at: Vector3, reach: number): ({ Types.Walker }, { Types.Walker })
	table.clear(list)

	local treaders = Treaders.Gather(at)

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart

		if character and humanoid and root and humanoid.Health > 0 and (root.Position - at).Magnitude <= reach then
			local velocity = root.AssemblyLinearVelocity
			local level = Vector3.new(velocity.X, 0, velocity.Z)

			table.insert(list, {
				Character = character,
				Root = root,
				Feet = root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0),
				Speed = level.Magnitude,
				Grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
				Local = player == Players.LocalPlayer,
				Wide = 0,
			})
		end
	end

	for _, treader in treaders do
		local length = if treader.Axis then treader.Axis.Magnitude else 0

		if treader.Grounded and (treader.Feet - at).Magnitude <= reach + length then
			table.insert(list, treader)
		end
	end

	return list, treaders
end

function Walkers.Reach(): number
	return Config.Grass.Reach + Config.Grass.PushRadius
end

return Walkers
