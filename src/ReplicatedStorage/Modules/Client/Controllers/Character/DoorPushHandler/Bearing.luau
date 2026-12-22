local Bearing = {}

function Bearing.Of(toward: Vector3, sign: number): number
	return math.deg(math.atan2(toward.X * sign, -toward.Z))
end

function Bearing.Near(bearing: number, last: number): number
	return last + (bearing - last + 180) % 360 - 180
end

return Bearing
