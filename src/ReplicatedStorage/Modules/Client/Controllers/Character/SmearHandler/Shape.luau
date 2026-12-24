local Shape = {}

function Shape.Axes(way: Vector3, half: Vector3): (Vector3, Vector3)
	if math.abs(way.Y) > 0.75 then
		return Vector3.xAxis * half.X, Vector3.zAxis * (half.Z * math.sign(way.Y))
	end

	local across = Vector3.yAxis:Cross(way).Unit

	return Vector3.yAxis * half.Y, across * (math.abs(across.X) * half.X + math.abs(across.Z) * half.Z)
end

function Shape.Depth(way: Vector3, half: Vector3): number
	return math.min(half.X / math.max(math.abs(way.X), 0.01), half.Y / math.max(math.abs(way.Y), 0.01), half.Z / math.max(math.abs(way.Z), 0.01))
end

return Shape
