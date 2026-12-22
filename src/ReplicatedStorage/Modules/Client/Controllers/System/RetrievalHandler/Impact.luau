local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

local Config = require("./Config")
local Types = require("./Types")

local Impact = {}

local free: { Types.Impact } = {}

local function make(): Types.Impact
	local settings = Config.Turret.Look.Impact

	local part = Instance.new("Part")
	part.Name = "Impact"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2

	local at = Instance.new("Attachment")
	at.Parent = part

	local light = Instance.new("PointLight")
	light.Color = settings.Flash.Color
	light.Brightness = settings.Flash.Brightness
	light.Range = settings.Flash.Range
	light.Enabled = false
	light.Parent = at

	return { Part = part, Light = light, Puffs = Puffs.Make(settings.Puffs, at) }
end

function Impact.Strike(point: Vector3, normal: Vector3, into: Instance)
	local impact = table.remove(free) or make()

	impact.Part.CFrame = CFrame.lookAlong(point + normal * 0.06, normal)
	impact.Part.Parent = into
	impact.Light.Enabled = true
	Puffs.Emit(impact.Puffs)

	task.delay(Config.Turret.Look.Impact.Flash.Life, function()
		impact.Light.Enabled = false
	end)

	task.delay(Puffs.Longest(Config.Turret.Look.Impact.Puffs), function()
		impact.Part.Parent = nil
		table.insert(free, impact)
	end)
end

return Impact
