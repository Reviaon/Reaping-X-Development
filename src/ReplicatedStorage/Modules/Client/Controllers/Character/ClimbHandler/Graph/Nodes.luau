local Types = require("../Types")

type Node = Types.Node
type Edge = Types.Edge

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Graph = Settings.Graph
	local UP = Vector3.yAxis

	local function cellOf(position: Vector3): Vector3
		return (position / Graph.Cell):Floor()
	end

	function ClimbHandler:_resetGraph()
		self.Nodes = {} :: { [Node]: boolean }
		self.Cells = {} :: { [Vector3]: { [Node]: boolean } }
		self.Patches = {} :: { [string]: number }
		self.Queue = {} :: { Types.Patch }
		self.Reading = nil
		self.Version = 0
		self.NextSeed = 0
		self.NextPrune = 0
		self.Seeded = nil
	end

	function ClimbHandler:_within(position: Vector3, radius: number): { Node }
		local span = math.ceil(radius / Graph.Cell)
		local center = cellOf(position)
		local found: { Node } = {}

		for x = -span, span do
			for y = -span, span do
				for z = -span, span do
					local cell = self.Cells[center + Vector3.new(x, y, z)]
					if not cell then continue end

					for node in cell do
						if (node.Position - position).Magnitude <= radius then
							table.insert(found, node)
						end
					end
				end
			end
		end

		return found
	end

	function ClimbHandler:_node(kind: "Ledge" | "Hold", position: Vector3, part: BasePart, normal: Vector3, out: number): Node
		return {
			Position = position,
			Normal = normal,
			Right = (-normal):Cross(UP).Unit,
			Kind = kind,
			Out = out,
			Part = part,
			Frame = part.CFrame,
			Cell = cellOf(position),
			Seen = os.clock(),
			Edges = {},
			Checked = setmetatable({}, { __mode = "k" }) :: any,
			Linked = -1,
		}
	end

	function ClimbHandler:_addNode(kind: "Ledge" | "Hold", lip: { Position: Vector3, Part: BasePart }, normal: Vector3): boolean
		local position = lip.Position

		for _, other in self:_within(position, Graph.Merge) do
			if (other.Position - position).Magnitude < 0.1 or other.Normal:Dot(normal) >= Graph.MergeFacing then
				other.Seen = os.clock()
				return false
			end
		end

		local out: number? = self:_hangOut(position, normal)
		if not out then return false end

		local node: Node = self:_node(kind, position, lip.Part, normal, out)
		local key = node.Cell

		self.Cells[key] = self.Cells[key] or {}
		self.Cells[key][node] = true
		self.Nodes[node] = true
		self.Version += 1

		return true
	end

	function ClimbHandler:_removeNode(node: Node)
		local cell = self.Cells[node.Cell]

		if cell then
			cell[node] = nil

			if next(cell) == nil then
				self.Cells[node.Cell] = nil
			end
		end

		self.Nodes[node] = nil

		for other in self.Nodes do
			other.Edges[node] = nil
		end
	end

	function ClimbHandler:_prune(now: number)
		if now < self.NextPrune then return end

		self.NextPrune = now + 5

		local keep: { [Node]: boolean } = {}
		local dropped: { Node } = {}

		for _, node in { self.Node or false, self:_target() or false } do
			if node then
				keep[node] = true
			end
		end

		for node in self.Nodes do
			if not keep[node] and now - node.Seen > Settings.Scan.Life then
				table.insert(dropped, node)
			end
		end

		for _, node in dropped do
			self:_removeNode(node)
		end

		for key, at in self.Patches do
			if now - at > Settings.Scan.Life then
				self.Patches[key] = nil
			end
		end
	end

	function ClimbHandler:_firm(node: Node): boolean
		local part = node.Part

		return part.Parent ~= nil and part.CanCollide and part.CFrame == node.Frame
	end

	function ClimbHandler:_solid(node: Node): boolean
		return self.Nodes[node] == true and self:_firm(node)
	end

	--@ `_solid`, and a hold whose rock has moved or gone is forgotten along with what was read of the faces, so they are read again
	function ClimbHandler:_sound(node: Node): boolean
		if self:_solid(node) then return true end

		self:_removeNode(node)
		table.clear(self.Patches)
		self.Seeded = nil

		return false
	end

	function ClimbHandler:_edge(from: Node, to: Node): Edge?
		local offset = to.Position - from.Position
		local distance = offset.Magnitude

		if distance < 1e-3 or distance > Graph.Leap or offset.Y > Graph.Up or -offset.Y > Graph.Down then return nil end

		local facing = from.Normal:Dot(to.Normal)
		local corner: Types.Corner? = self:_corner(from, to)
		local round = if corner and not corner.Gentle then corner else nil

		if facing < Graph.Facing and not round then return nil end

		local level = from.Kind == "Ledge" and to.Kind == "Ledge" and math.abs(offset.Y) <= Graph.ShimmyRise
		local kind: "Shimmy" | "Reach" | "Leap" = "Leap"

		if round then
			kind = if level then "Shimmy" else "Reach"
		elseif level and distance <= Graph.Shimmy and facing >= Graph.ShimmyFacing then
			kind = "Shimmy"
		elseif distance <= Graph.Reach then
			kind = "Reach"
		end

		if round then
			local at = self:_hangPoint(from)

			for index = 1, 4 do
				local ahead = self:_round(from, to, round, index / 4)
				if workspace:Raycast(at, ahead - at, self:_rays()) then return nil end

				at = ahead
			end
		elseif kind ~= "Shimmy" then
			local at = self:_hangPoint(from)
			if workspace:Raycast(at, self:_hangPoint(to) - at, self:_rays()) then return nil end
		end

		return {
			To = to,
			Kind = kind,
			Direction = offset.Unit,
			Distance = if round then round.Length else distance,
			Corner = corner,
			Face = if round then round.Face else nil,
		}
	end

	function ClimbHandler:_edges(node: Node): { [Node]: Edge }
		if node.Linked == self.Version then return node.Edges end

		node.Linked = self.Version

		for _, other in self:_within(node.Position, Graph.Leap) do
			if other == node or node.Checked[other] then continue end

			node.Checked[other] = true
			node.Edges[other] = self:_edge(node, other)
		end

		return node.Edges
	end

	--@ The hold that lies best the way the keys point, of those the body can get to
	function ClimbHandler:_pick(node: Node, input: Vector2, facing: number, perStud: number, accept: (Edge) -> boolean): Edge?
		if input.Magnitude < 1e-3 then return nil end

		local wanted = input.Unit

		while true do
			local best: Edge?, most = nil, -math.huge

			for other, edge in self:_edges(node) do
				if edge.Open == false or not self:_sound(other) or not accept(edge) then continue end

				local run = edge.Face or Vector2.new(edge.Direction:Dot(node.Right), edge.Direction.Y)
				if run.Magnitude < 1e-3 then continue end

				local alignment = run.Unit:Dot(wanted)
				local score = alignment - edge.Distance * perStud

				if alignment >= facing and score > most then
					best, most = edge, score
				end
			end

			if not best or self:_open(node, best) then return best end
		end
	end
end
