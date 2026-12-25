local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

local Config = require("./Config")
local Footsteps = require("../FootstepHandler/Types")

local Dust = {}

local WHITE = Color3.new(1, 1, 1)

local settings = Config.Dust

local function facing(part: BasePart, way: Vector3): Attachment
	local at = Instance.new("Attachment")
	at.CFrame = CFrame.lookAlong(Vector3.zero, way)
	at.Parent = part

	return at
end

local burst = Puffs.Pooled(function()
	local part = Puffs.Host("FallDust")
	local puffs = Puffs.Make(settings.Up, facing(part, Vector3.yAxis))
	local lift = math.tan(math.rad(settings.Tilt))

	for spoke = 1, settings.Spokes do
		local turn = 2 * math.pi * spoke / settings.Spokes

		for _, puff in Puffs.Make(settings.Out, facing(part, Vector3.new(math.cos(turn), lift, math.sin(turn)))) do
			table.insert(puffs, puff)
		end
	end

	return { Part = part, Puffs = puffs }
end, math.max(Puffs.Longest(settings.Out), Puffs.Longest(settings.Up)))

function Dust.Burst(floor: Footsteps.Ground, harm: number)
	if (workspace.CurrentCamera.CFrame.Position - floor.Position).Magnitude > settings.Range then return end

	burst(
		CFrame.new(floor.Position + floor.Normal * settings.Over) * CFrame.fromRotationBetweenVectors(Vector3.yAxis, floor.Normal),
		(settings.Soil[floor.Material] or floor.Color):Lerp(WHITE, settings.Pale),
		settings.Least + (1 - settings.Least) * harm
	)
end

return Dust
