local Paint = {
	Soft = "rbxassetid://1075864321",
	Grit = "rbxassetid://113398526623218",
	Crack = "rbxassetid://105215417198208",
	Haze = "rbxasset://textures/particles/smoke_main.dds",
}

function Paint.Fade(...: number): NumberSequence
	local values = { ... }
	local keypoints = {}

	for index, value in values do
		table.insert(keypoints, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end

	return NumberSequence.new(keypoints)
end

function Paint.Shade(...: Color3): ColorSequence
	local values = { ... }
	if #values == 1 then return ColorSequence.new(values[1]) end

	local keypoints = {}

	for index, value in values do
		table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end

	return ColorSequence.new(keypoints)
end

return Paint
