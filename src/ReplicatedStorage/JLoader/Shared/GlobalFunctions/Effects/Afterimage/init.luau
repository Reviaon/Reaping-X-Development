local Config = require("@self/Config")

local Afterimage = {}

Afterimage.Emitter = Config.Emitter

function Afterimage.Color(character: Instance?): Color3?
	if not character then return nil end

	for _, name in Config.Parts do
		local part = character:FindFirstChild(name)

		if part and part:IsA("BasePart") then
			return part.Color
		end
	end

	return nil
end

function Afterimage.Recolor(effect: Instance?, character: Instance?): boolean
	local color = Afterimage.Color(character)
	if not effect or not color then return false end

	local tinted = false

	for _, descendant in effect:GetDescendants() do
		if descendant:IsA("ParticleEmitter") and descendant.Name == Config.Emitter then
			descendant.Color = ColorSequence.new(color)
			tinted = true
		end
	end

	return tinted
end

return Afterimage
