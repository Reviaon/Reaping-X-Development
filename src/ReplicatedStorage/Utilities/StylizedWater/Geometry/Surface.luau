local Types = require("../Types")

local Surface = {}

function Surface.FromPart(part: BasePart, offset: number): Types.Surface
	local frame = part.CFrame
	local axes = { frame.XVector, frame.YVector, frame.ZVector }
	local sizes = { part.Size.X, part.Size.Y, part.Size.Z }

	local up = 1
	for index = 2, 3 do
		if math.abs(axes[index].Y) > math.abs(axes[up].Y) then
			up = index
		end
	end
	local across = if up == 1 then 2 else 1
	local along = 6 - up - across

	local upAxis = axes[up] * math.sign(axes[up].Y)
	local top = frame.Position + upAxis * (sizes[up] / 2) + Vector3.yAxis * offset
	local flat = Vector3.new(axes[across].X, 0, axes[across].Z)
	local right = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis

	local radius: number? = nil
	if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder and up == 1 then
		radius = math.min(sizes[2], sizes[3]) / 2
	elseif part:IsA("Part") and part.Shape == Enum.PartType.Ball then
		radius = sizes[1] / 2
	end

	return {
		CFrame = CFrame.fromMatrix(top, right, Vector3.yAxis),
		SizeX = sizes[across],
		SizeZ = sizes[along],
		Radius = radius,
	}
end

return Surface

