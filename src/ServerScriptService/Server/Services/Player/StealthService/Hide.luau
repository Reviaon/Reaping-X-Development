local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")

local Hide = {}

local function feetOf(character: Model): Vector3?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or not root or humanoid.Health <= 0 then return nil end

	local legs = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight

	return root.Position - Vector3.new(0, root.Size.Y / 2 + legs, 0)
end

function Hide.Check(character: Model): boolean
	if character:GetAttribute(Config.Attribute) ~= true then return false end

	for _, name in Config.Betrayed do
		if character:GetAttribute(name) == true then return false end
	end

	local feet = feetOf(character)
	if not feet then return false end

	local grass = Config.Grass
	local hidden = character:GetAttribute(Config.Stealthed) == true
	local share = if hidden then grass.Keep else grass.Share

	return Jloader.GetService("EnvironmentService"):GrassCovering(feet, share, grass.Height) > 0
end

function Hide.Run(onHidden: (Model) -> ())
	while true do
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if not character then continue end

			local hidden = Hide.Check(character)

			if (character:GetAttribute(Config.Stealthed) == true) ~= hidden then
				character:SetAttribute(Config.Stealthed, if hidden then true else nil)

				if hidden then
					onHidden(character)
				end
			end
		end

		task.wait(Config.Poll)
	end
end

return Hide
