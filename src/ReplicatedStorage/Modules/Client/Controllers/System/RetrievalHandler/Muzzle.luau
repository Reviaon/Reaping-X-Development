local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

local Config = require("./Config")
local Types = require("./Types")

local Muzzle = {}

function Muzzle.Make(muzzles: { Attachment }): { Types.Flash }
	local settings = Config.Turret.Flash
	local flashes = {}

	for _, muzzle in muzzles do
		local at = Instance.new("Attachment")
		at.Name = "Flash"
		at.Parent = muzzle.Parent

		local light = Instance.new("PointLight")
		light.Color = settings.Color
		light.Brightness = settings.Brightness
		light.Range = settings.Range
		light.Enabled = false
		light.Parent = at

		table.insert(flashes, { Muzzle = muzzle, At = at, Light = light, Puffs = Puffs.Make(Config.Turret.Look.Muzzle, at), Shots = 0 })
	end

	return flashes
end

function Muzzle.Flash(flash: Types.Flash, toward: Vector3)
	local from = flash.Muzzle.WorldPosition

	flash.At.WorldCFrame = CFrame.lookAt(from, from + toward)
	flash.Light.Enabled = true
	flash.Shots += 1

	Puffs.Emit(flash.Puffs)

	local shot = flash.Shots

	task.delay(Config.Turret.Flash.Life, function()
		if flash.Shots == shot then
			flash.Light.Enabled = false
		end
	end)
end

return Muzzle
