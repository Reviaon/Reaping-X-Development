--[[@
	**Held**: empties the hand for a moment after one is thrown off a stack, for everyone, until the next is in it
]]
local Config = require("./Config")

local Held = {}

function Held.Redraw(character: Model)
	local hidden: { [BasePart]: number } = {}

	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute(Config.RigPart) and part.Transparency < 1 then
			hidden[part] = part.Transparency
			part.Transparency = 1
		end
	end

	task.delay(Config.Redraw, function()
		for part, transparency in hidden do
			part.Transparency = transparency
		end
	end)
end

return Held
