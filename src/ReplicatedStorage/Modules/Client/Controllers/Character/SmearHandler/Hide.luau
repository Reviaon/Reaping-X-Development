local Types = require("./Types")

local Hide = {}

function Hide.Clear(limb: Types.Limb): boolean
	for _, part in limb.Covers do
		if part.LocalTransparencyModifier > 0 then return false end
	end

	return true
end

function Hide.On(limb: Types.Limb)
	for _, part in limb.Covers do
		if part.LocalTransparencyModifier == 0 then
			part.LocalTransparencyModifier = 1
			limb.Hidden[part] = true
		end
	end
end

function Hide.Off(limb: Types.Limb)
	for part in limb.Hidden do
		if part.LocalTransparencyModifier == 1 then
			part.LocalTransparencyModifier = 0
		end
	end

	table.clear(limb.Hidden)
end

return Hide
