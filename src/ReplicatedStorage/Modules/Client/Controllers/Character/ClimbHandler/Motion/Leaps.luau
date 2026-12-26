local RootMotion = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/RootMotion")
local Types = require("../Types")

type Node = Types.Node
type Edge = Types.Edge
type Side = Types.Side

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Lunge = Settings.Lunge
	local Dyno = Settings.Dyno
	local Graph = Settings.Graph
	local Paths = script.Parent.Parent.Paths
	local SET_OFF = 0.3

	local lungePaths: { [string]: Types.LungePath } = {}

	function ClimbHandler:_path(name: string): RootMotion.Path
		return require(Paths:FindFirstChild(name)) :: any
	end

	--@ A lunge's own path laid along the line to where it ends: the share of the way, how far beside the line, and how far off the rock
	local function lungePath(name: string): Types.LungePath
		local known = lungePaths[name]
		if known then return known end

		local path = ClimbHandler:_path(name)
		local count = #path.T
		local x, y = path.X[count], path.Y[count]
		local squared = x * x + y * y
		local made: Types.LungePath = { Along = {}, Side = {}, Out = path.Z, Distance = math.sqrt(squared) }

		for index = 1, count do
			made.Along[index] = (path.X[index] * x + path.Y[index] * y) / squared
			made.Side[index] = (path.X[index] * y - path.Y[index] * x) / squared
		end

		lungePaths[name] = made

		return made
	end

	local function nearest<T>(list: { T & { Angle: number } }, angle: number): T
		local best = list[1]

		for _, entry in list do
			if math.abs(entry.Angle - angle) < math.abs(best.Angle - angle) then
				best = entry
			end
		end

		return best
	end

	--@ The path up to the bend window drawn out or in to suit the gap, so a short leap doesn't rush and then crawl; and turned toward the hold, for a clip that only travels one way
	local function fitted(path: RootMotion.Path, gap: Vector3, aim: boolean?): RootMotion.Path
		local window = path.Window
		if not window then return path end

		local set = RootMotion.Point(path, window.From)
		if set.Magnitude < 1e-2 then return path end

		local whole = RootMotion.Point(path, window.To)
		local authored = Vector2.new(whole.X, whole.Y).Magnitude
		local scale = if authored > 1e-2 then math.clamp(Vector2.new(gap.X, gap.Y).Magnitude / authored, Dyno.Fit.Min, Dyno.Fit.Max) else 1
		local turn = if aim then math.atan2(gap.X, gap.Y) - math.atan2(set.X, set.Y) else 0
		local cos, sin = math.cos(turn) * scale, math.sin(turn) * scale
		local shiftX, shiftY = set.X * cos + set.Y * sin - set.X * scale, set.Y * cos - set.X * sin - set.Y * scale
		local copy = table.clone(path)

		copy.X, copy.Y = table.create(#path.T), table.create(#path.T)

		for index, time in path.T do
			local x, y = path.X[index], path.Y[index]
			local early = time <= window.From

			copy.X[index] = if early then x * cos + y * sin else x * scale + shiftX
			copy.Y[index] = if early then y * cos - x * sin else y * scale + shiftY
		end

		return copy
	end

	--@ Where in its clip a leap is joined: just before the body sets off, or for one already on its way up, where the clip rises as fast as it does
	local function joining(path: RootMotion.Path, speed: number?): number
		if speed then
			for index = 2, #path.T do
				local rate = (path.Y[index] - path.Y[index - 1]) / (path.T[index] - path.T[index - 1])
				if rate >= speed then return path.T[index - 1] end
			end
		end

		for _, time in path.T do
			if RootMotion.Point(path, time).Magnitude >= SET_OFF then return math.max(time - Settings.WindUp, 0) end
		end

		return 0
	end

	--@ A Space pressed while the hands were busy goes off once they are free
	function ClimbHandler:_tryLeap(): boolean
		local pressed: number? = self.LeapAt
		if not pressed then return false end

		if os.clock() - pressed > Settings.Buffer then
			self.LeapAt = nil
			return false
		end

		if not self:_leap() then return false end

		self.LeapAt = nil

		return true
	end

	--@ Whether Space goes that way off the wall altogether, rather than with a lunge
	function ClimbHandler:_flown(node: Node, edge: Edge): boolean
		local _, angle = self:_bearing(node, edge)

		return edge.Distance > Lunge.Under or (angle >= Dyno.Side.From and angle <= Dyno.Side.To)
	end

	--@ Space: up onto the ledge with nothing held, else to the hold that way. Toward nothing it does nothing, so a slip of the thumb isn't a death
	function ClimbHandler:_leap(): boolean
		local now = os.clock()
		if now < (self.LeapReady or 0) then return false end

		local move = self.Move
		if move and move.Kind == "Lunge" and not (move.Cuts and move.Clock and move.Clock >= move.Cuts) then return false end

		local node: Node = if move then (if move.Alpha >= 0.5 then move.To else move.From) else self.Node
		local held: Vector2 = self:_input()

		if held.Magnitude == 0 then
			held = self.LeapWay or held
		end

		if held.Magnitude == 0 and self:_over() then return true end

		local input = if held.Magnitude == 0 then Vector2.yAxis else held

		local function allowed(edge: Edge): boolean
			local to = edge.To
			if edge.Kind == "Shimmy" then return false end

			local along = node.Kind == "Ledge" and to.Kind == "Ledge"
				and math.abs(to.Position.Y - node.Position.Y) <= Graph.ShimmyRise
				and node.Normal:Dot(to.Normal) >= Graph.ShimmyFacing

			return not (along and self:_joined(node, to))
		end

		local pick = Settings.Pick
		local edge: Edge? = self:_pick(node, input, pick.Aim, pick.PerStud, allowed) or self:_pick(node, input, pick.Facing, pick.PerStud, allowed)

		if not edge then return input.Y > 0 and self:_over() end

		if move then
			self.SwingOffset += self:_anchor() - self:_hangPoint(node)
		end

		self:_endStep()
		self.Node = node
		self.Move = nil
		self.Arrived = nil

		if edge.Corner and not edge.Corner.Gentle then
			self:_beginStep(edge)
		elseif self:_flown(node, edge) then
			self:_dyno(edge)
		else
			self:_lunge(edge)
		end

		return true
	end

	--@ Whether two holds are on one unbroken ledge, which is shimmied and never leapt along
	function ClimbHandler:_joined(from: Node, to: Node): boolean
		local at, last = from, from

		for _ = 1, 8 do
			local ahead: Node?, nearestLeft = nil, (to.Position - at.Position).Magnitude

			for other, edge in self:_edges(at) do
				if edge.Kind ~= "Shimmy" or other == last then continue end
				if other == to then return true end

				local left = (to.Position - other.Position).Magnitude

				if left < nearestLeft then
					ahead, nearestLeft = other, left
				end
			end

			if not ahead then return false end

			at, last = ahead, at
		end

		return false
	end

	function ClimbHandler:_lunge(edge: Edge)
		local node: Node = self.Node
		local x, angle = self:_bearing(node, edge)
		local side: Side = if x < 0 then "Left" else "Right"
		local shape: Types.LungeShape = nearest(Lunge.Shapes, angle)
		local frame = 1 / 60 / Lunge.Rate
		local total = Lunge.Frames * frame
		local cuts = (Lunge.Frames - Lunge.Cancel) * frame

		self.Move = {
			Kind = "Lunge",
			From = node,
			To = edge.To,
			Alpha = 0,
			Length = math.max(edge.Distance, 1e-3),
			Side = if x < 0 then -1 else 1,
			Clock = 0,
			Begin = shape.Travel.From * frame,
			Time = (shape.Travel.To - shape.Travel.From) * frame,
			Total = total,
			Cuts = cuts,
			Path = lungePath(shape.Paths[side]),
			Arc = edge.Arc,
		} :: Types.Move

		self.LeapReady = os.clock() + cuts
		self:_setState("Lunge")

		self:_playStep({
			From = node,
			To = edge.To,
			Lead = side,
			Started = os.clock(),
			Total = total,
			Skip = 0,
			Hands = ClimbHandler.Windows(shape.Hands, Lunge.Frames),
			Tracks = {},
			Ends = 0,
		} :: Types.Step, { { Name = shape.Clips[side], Weight = 1 } })
	end

	--@ The clip for a leap, its path fitted to the gap, and where in it the body sets off
	local function plan(self, node: Node, edge: Edge, start: CFrame): (Types.Launch, RootMotion.Path, CFrame, number)
		local x, angle = self:_bearing(node, edge)
		local launch: Types.Launch = nearest(Dyno.Launches, angle)[if x < 0 then "Left" else "Right"]
		local landing = ClimbHandler.Facing(self:_hangPoint(edge.To), edge.To.Normal)
		local path = fitted(self:_path(launch.Path), start:VectorToObjectSpace(landing.Position - start.Position), launch.Aim)

		return launch, path, landing, joining(path, node.Speed)
	end

	--@ Whether a body fits all the way along a leap's own path
	function ClimbHandler:_flies(node: Node, edge: Edge): boolean
		local start = ClimbHandler.Facing(self:_hangPoint(node), node.Normal)
		local _, path, landing, begun = plan(self, node, edge, start)
		local from = start * RootMotion.Sample(path, begun):Inverse()
		local last = (path.Window :: RootMotion.Window).To
		local at = start

		for step = 1, Dyno.Checks do
			local ahead = RootMotion.Evaluate(path, from, landing, begun + (last - begun) * step / Dyno.Checks)
			if not self:_passes(at.Position, ahead.Position, -at.LookVector) then return false end

			at = ahead
		end

		return true
	end

	function ClimbHandler:_dyno(edge: Edge)
		local node: Node = self.Node
		local root: BasePart = self.Root
		local launch, path, landing, begun = plan(self, node, edge, root.CFrame)
		local window = path.Window :: RootMotion.Window
		local track = self:_shot(launch.Clip, launch.Rate)
		if not track then return end

		local mover = self.Climb:Add(RootMotion.new(root, path, landing, root.CFrame * RootMotion.Sample(path, begun):Inverse()))

		track.TimePosition = begun
		self.Run = nil
		self:_movers(false)
		self.LeapReady = os.clock() + (window.To - begun) / launch.Rate
		self.Flight = {
			From = node,
			Target = edge.To,
			Mover = mover,
			Track = track,
			Until = window.To,
			Velocity = (landing.Position - root.Position) / ((window.To - window.From) / launch.Rate),
		} :: Types.Flight

		self:_setState("Dyno")
		mover:Play(track)
	end

	function ClimbHandler:_stepDyno()
		local flight: Types.Flight = self.Flight

		if not self:_solid(flight.Target) then
			self:_fall()
			return
		end

		if flight.Mover.Playing and flight.Track.TimePosition < flight.Until then return end

		self.Climb:Remove(flight.Mover)

		if (self:_hangPoint(flight.Target) - self.Root.Position).Magnitude > Dyno.Radius then
			self:_fall()
			return
		end

		self:_give(flight.Velocity.Magnitude)
		self:_attach(flight.Target, flight.Velocity)

		if flight.Onward then
			self:_onward(flight.Target)
		end
	end
end
