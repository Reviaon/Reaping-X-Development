--[[@
	**Paint**: the colours and sheets every flame in the game shares, taken from Jae's campfire and `OnFire` rig, so what a fire sets alight burns like the fire
]]
local Paint = {}

Paint.Body = "rbxassetid://113156214001515" --@ 4x4 sheet: the ragged heart of a fire, breaking up as it goes
Paint.Licks = "rbxassetid://16860267787" --@ 4x4 sheet: one tongue of flame twisting upward
Paint.Ember = "rbxassetid://127186152406798"

Paint.Smoke = "rbxassetid://12131483712" --@ 4x4 sheet: smoke curling up, from the footstep dust
Paint.Soot = ColorSequence.new(Color3.fromRGB(46, 42, 40), Color3.fromRGB(88, 84, 82))

Paint.Heat = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 75, 51)),
	ColorSequenceKeypoint.new(0.32, Color3.fromRGB(255, 73, 41)),
	ColorSequenceKeypoint.new(0.59, Color3.fromRGB(39, 0, 0)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(39, 39, 39)),
})

Paint.Glow = Color3.fromRGB(255, 120, 40)

function Paint.Curve(...: { number }): NumberSequence
	local points = {}

	for index, key in { ... } do
		points[index] = NumberSequenceKeypoint.new(key[1], key[2], key[3] or 0)
	end

	return NumberSequence.new(points)
end

return Paint
