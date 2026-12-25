local Types = require("../Types")

type Node = Types.Node
type Corner = Types.Corner

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Config = Settings.Corner
	local UP = Vector3.yAxis

	function ClimbHandler:_probeCorners(node: Node)
		local probe = Config.Probe
		local rays = self:_rays()
		local level = node.Position - UP * probe.Drop

		for _, side in { node.Right, -node.Right } do
			local across = side * probe.Reach

			self:_found(workspace:Raycast(level + node.Normal * node.Out, across, rays), true)

			for _, depth in probe.Depths do
				local front = level + across + node.Normal * Settings.Scan.Standoff
				local ahead = workspace:Raycast(front, -node.Normal * (Settings.Scan.Standoff + depth), rays)

				self:_found(ahead or workspace:Raycast(level + across - node.Normal * depth, -across, rays), true)
			end
		end
	end

	--@ Where two faces meet, and how the body gets from one to the other; nil where they don't
	function ClimbHandler:_corner(from: Node, to: Node): Corner?
		local a, b = from.Normal, to.Normal
		local dot = a:Dot(b)

		if dot >= math.cos(Config.Bend) or dot < math.cos(Config.Most) then return nil end

		local determinant = a.X * b.Z - a.Z * b.X
		if math.abs(determinant) < 1e-3 then return nil end

		local alongA, alongB = from.Position:Dot(a), to.Position:Dot(b)
		local center = Vector3.new((alongA * b.Z - a.Z * alongB) / determinant, 0, (a.X * alongB - alongA * b.X) / determinant)
		local fromSide = (from.Position - center):Dot(from.Right)
		local toSide = (to.Position - center):Dot(to.Right)
		local face = Vector2.new(toSide - fromSide, to.Position.Y - from.Position.Y)

		if face.Magnitude < 1e-3 or face.Magnitude > Config.Link then return nil end

		local square = math.abs(math.acos(math.clamp(dot, -1, 1)) - math.pi / 2) <= Config.Square
		if not square and fromSide * toSide > 0 then return nil end

		return {
			Center = center,
			From = fromSide,
			To = toSide,
			FromOff = (from.Position + a * from.Out - center):Dot(b),
			ToOff = (to.Position + b * to.Out - center):Dot(a),
			Dot = dot,
			Turn = math.atan2(a:Cross(b).Y, dot),
			Outer = (b - a):Dot(to.Position - from.Position) > 0,
			Square = square,
			Gentle = dot >= math.cos(Config.Angle),
			Face = face.Unit,
			Length = face.Magnitude,
		}
	end

	--@ The hang point `alpha` of the way round and the way out from the rock there. Outside, the body pivots on the edge; in a nook it keeps its width off both walls. A square corner is one turn; a bend is followed where the ledge bends
	function ClimbHandler:_round(from: Node, to: Node, corner: Corner, alpha: number, out: number?): (Vector3, Vector3)
		local share = math.clamp(alpha, 0, 1)
		local bulge = math.sin(share * math.pi)
		local hang = from.Out + (to.Out - from.Out) * share
		local clear = if corner.Square then Config.Clear else 0
		local turned = share

		if corner.Outer and not corner.Square then
			local before, after = math.abs(corner.From), math.abs(corner.To)
			local lead, trail = math.min(Config.Blend, before), math.min(Config.Blend, after)

			if lead + trail > 1e-3 then
				local across = math.clamp(((before + after) * share - (before - lead)) / (lead + trail), 0, 1)
				turned = across * across * (3 - 2 * across)
			end
		end

		local turn = CFrame.fromAxisAngle(UP, corner.Turn * turned)
		local normal = turn:VectorToWorldSpace(from.Normal)
		local flat: Vector3

		if corner.Outer then
			local side = corner.From + (corner.To - corner.From) * share
			flat = normal * (hang + bulge * clear) + turn:VectorToWorldSpace(from.Right) * side
		else
			local angle = math.abs(corner.Turn)
			local push = math.min(bulge * 2, 1)

			local function off(base: number, by: number): number
				local need = hang * math.cos(by) + Config.Width * math.sin(by) + clear
				return base + math.max(need - base, 0) * push
			end

			local offFrom = off(from.Out + (corner.ToOff - from.Out) * share, angle * share)
			local offTo = off(corner.FromOff + (to.Out - corner.FromOff) * share, angle * (1 - share))
			local dot = corner.Dot
			local scale = 1 - dot * dot

			flat = from.Normal * ((offFrom - dot * offTo) / scale) + to.Normal * ((offTo - dot * offFrom) / scale)
		end

		local height = from.Position.Y + (to.Position.Y - from.Position.Y) * share - Settings.Hang.Drop

		return Vector3.new(corner.Center.X, height, corner.Center.Z) + flat + normal * (out or 0), normal
	end
end
