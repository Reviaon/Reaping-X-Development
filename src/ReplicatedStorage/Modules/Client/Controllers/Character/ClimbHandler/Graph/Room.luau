local Types = require("../Types")

type Node = Types.Node
type Edge = Types.Edge
type Corner = Types.Corner

type Box = { Size: Vector3, Offset: Vector3 }

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Room = Settings.Room
	local UP = Vector3.yAxis

	local probe = Instance.new("Part")
	probe.Anchored = true

	local function boxAt(box: Box, root: Vector3, normal: Vector3): CFrame
		return CFrame.lookAt(root, root - normal) * CFrame.new(box.Offset)
	end

	function ClimbHandler:_filled(frame: CFrame, size: Vector3): boolean
		self:_rays()
		probe.Size = size
		probe.CFrame = frame

		return #workspace:GetPartsInPart(probe, self.Overlap) > 0
	end

	--@ Whether the body gets from one place of its root to another with nothing in the way
	function ClimbHandler:_passes(from: Vector3, to: Vector3, normal: Vector3): boolean
		local way = to - from
		if way.Magnitude < 1e-2 then return true end

		return workspace:Blockcast(boxAt(Room.Body, from, normal), Room.Body.Size, way, self:_rays()) == nil
	end

	local function hangs(self, lip: Vector3, normal: Vector3, out: number): boolean
		local rays = self:_rays()
		local origin = lip + normal * out
		local drop = UP * (Settings.Hang.Drop + 0.5)

		if workspace:Raycast(origin, -drop, rays) or workspace:Raycast(origin - drop, drop, rays) then return false end

		local hands = origin - UP * 0.25
		local across = (-normal):Cross(UP).Unit * Room.Hands

		if workspace:Raycast(hands - across, across * 2, rays) or workspace:Raycast(hands + across, -across * 2, rays) then return false end

		return not self:_filled(boxAt(Room.Body, origin - UP * Settings.Hang.Drop, normal), Room.Body.Size)
	end

	--@ How far off the face a body hangs from this lip: as near as it fits. Nil where it doesn't, or where the ground is so near that it would stand
	function ClimbHandler:_hangOut(lip: Vector3, normal: Vector3): number?
		for _, out in Settings.Hang.Outs do
			if not hangs(self, lip, normal, out) then continue end

			local under = workspace:Raycast(lip + normal * out - UP * Settings.Hang.Drop, -UP * Settings.Hang.Legs, self:_rays())

			return if under and under.Normal.Y > Settings.Top then nil else out
		end

		return nil
	end

	--@ Where the root is along a move between two holds, and the way out from the rock there. The same for looking whether a body fits as for moving it
	function ClimbHandler:_between(from: Node, to: Node, corner: Corner?, share: number, out: number): (Vector3, Vector3)
		if corner then return self:_round(from, to, corner, share, out) end

		local blended = from.Normal:Lerp(to.Normal, math.clamp(share, 0, 1))
		local normal = if blended.Magnitude > 1e-3 then blended.Unit else to.Normal

		return self:_hangPoint(from):Lerp(self:_hangPoint(to), share) + normal * out, normal
	end

	--@ How far out a way that swings out by `arc` is, `share` of the way along
	function ClimbHandler.Swung(share: number, arc: number?): number
		return if arc then math.sin(math.clamp(share, 0, 1) * math.pi) * arc else 0
	end

	local function clears(self, from: Node, edge: Edge, arc: number): boolean
		local corner = if edge.Kind == "Leap" then nil else edge.Corner
		local steps = if corner or arc > 0 then Room.Steps else 1
		local at, normal = self:_between(from, edge.To, corner, 0, 0)

		for step = 1, steps do
			local share = step / steps
			local ahead, turned = self:_between(from, edge.To, corner, share, ClimbHandler.Swung(share, arc))
			if not self:_passes(at, ahead, normal) then return false end

			at, normal = ahead, turned
		end

		return true
	end

	--@ Whether the body gets from a hold to the next. Worked out once, when that way is first wanted
	function ClimbHandler:_open(from: Node, edge: Edge): boolean
		if edge.Open ~= nil then return edge.Open == true end

		local open = false

		if edge.Kind == "Leap" and self:_flown(from, edge) then
			open = self:_flies(from, edge)
		else
			for _, arc in Room.Arcs do
				if clears(self, from, edge, arc) then
					open, edge.Arc = true, arc
					break
				end
			end
		end

		edge.Open = open

		return open
	end

	--@ Where the root ends up going over a hold: on the floor behind it, or past a wall too thin to stand on, and then how far down the ground is
	local function standing(self, node: Node): (Vector3?, number)
		local pull = Settings.PullUp
		local rays = self:_rays()
		local hang = self:_hangPoint(node)

		for _, depth in pull.Depths do
			local over = node.Position - node.Normal * depth
			local floor = workspace:Raycast(over + UP * pull.Above, -UP * (pull.Above + pull.Slack), rays)
			if floor and floor.Normal.Y <= Settings.Top then continue end

			local stand = (if floor then floor.Position else over) + UP * pull.Stand
			if self:_filled(boxAt(Room.Stand, stand, node.Normal), Room.Stand.Size) then continue end

			local out = hang + node.Normal * pull.Out + UP * math.max((node.Low or hang.Y) - hang.Y, 0)
			local up = Vector3.new(out.X, stand.Y, out.Z)
			if not self:_passes(out, up, node.Normal) or not self:_passes(up, stand, node.Normal) then continue end

			if floor then return stand, 0 end

			local ground = workspace:Raycast(stand, -UP * (pull.Stand + pull.Below), rays)

			return stand, if ground then ground.Distance - pull.Stand else math.huge
		end

		return nil, 0
	end

	function ClimbHandler:_stand(node: Node): Vector3?
		if node.Stand == nil then
			local stand, fall = standing(self, node)

			node.Stand = stand or false
			node.Fall = fall
		end

		return node.Stand or nil
	end

	--@ Rock pushes again once a climb ends. A body that is in it then is put clear first
	function ClimbHandler:_comeClear()
		local root: BasePart = self.Root
		local back = -root.CFrame.LookVector
		local solid: { BasePart } = self.Solid

		local function clear(shift: Vector3): boolean
			for _, part in solid do
				if self:_filled(part.CFrame + shift, part.Size * 0.85) then return false end
			end

			return true
		end

		for _, out in Room.Free do
			if not clear(back * out) then continue end

			if out > 0 then
				root.CFrame += back * out
			end

			return
		end
	end
end
