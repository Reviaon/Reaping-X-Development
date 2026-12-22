return function(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end
