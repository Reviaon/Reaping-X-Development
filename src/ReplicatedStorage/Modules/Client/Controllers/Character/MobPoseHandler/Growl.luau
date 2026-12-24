--[[@
	**Growl**: the low growl of a mob staring somebody down: caught creeping up, or under someone it can't reach
	- **`MobLook`** carries it (`Marks` in `Config`); the sound is `Mobs.<Name>.Growl`, a mob without one stays quiet
	- **Cut off** as it moves again, so the growl stopping is the last warning before the charge
]]
local GlobalFunctions = require("@game/ReplicatedStorage/JLoader").GlobalFunctions

local Config = require("./Config")
local Types = require("./Types")

local Growl = {}

function Growl.Find(model: Model): Types.Growl?
	local path = `Mobs.{model:GetAttribute(Config.Mob)}.Growl`
	if not GlobalFunctions.SoundService:Has(path) then return nil end

	return { Model = model, Path = path, NextAt = 0 }
end

function Growl.Rest(growl: Types.Growl)
	if not growl.Sound then return end

	GlobalFunctions.SoundService:Stop(growl.Sound, Config.Growl.Fade)
	growl.Sound = nil
end

function Growl.Step(growl: Types.Growl, root: BasePart, now: number)
	local look = growl.Model:GetAttribute(Config.Attribute)

	if typeof(look) ~= "Vector3" or look.Z < Config.Marks.Growl then
		Growl.Rest(growl)
		return
	end

	if growl.Sound or now < growl.NextAt then return end

	growl.NextAt = now + Config.Growl.Again
	growl.Sound = GlobalFunctions.SoundService:Play(growl.Path, { Parent = root, FadeIn = Config.Growl.In })
end

return Growl
