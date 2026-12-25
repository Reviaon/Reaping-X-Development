local Types = require("../Types")

type Node = Types.Node
type Edge = Types.Edge
type Move = Types.Move
type Side = Types.Side

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Step = Settings.Step
	local Shimmy = Settings.Shimmy

	local function isShimmy(edge: Edge): boolean
		return edge.Kind == "Shimmy"
	end

	--@ How a move runs on the face: along it to the right, and degrees off straight up
	function ClimbHandler:_bearing(node: Node, edge: Edge): (number, number)
		local x = if edge.Face then edge.Face.X else edge.Direction:Dot(node.Right)
		local y = if edge.Face then edge.Face.Y else edge.Direction.Y

		return x, math.deg(math.atan2(math.abs(x), y))
	end

	function ClimbHandler.Windows(frames: Types.HandFrames, count: number): Types.Hands
		local function window(hand: { Lift: number, Plant: number }): Types.Hand
			return {
				Lift = hand.Lift / count,
				Plant = hand.Plant / count,
				Out = frames.Fade.Out / count,
				In = frames.Fade.In / count,
			}
		end

		return { Lead = window(frames.Lead), Trail = window(frames.Trail) }
	end

	function ClimbHandler:_leadHand(x: number, alternate: boolean?): Side
		local lead: Side

		if not alternate and math.abs(x) > Step.SideLead then
			lead = if x > 0 then "Right" else "Left"
		else
			lead = if self.LastLead == "Right" then "Left" else "Right"
		end

		self.LastLead = lead

		return lead
	end

	--@ Sideways along a ledge is a shimmy; any other way is a hand to the hold that lies there. With none on a diagonal, the body carries on along the ledge until one does
	function ClimbHandler:_startMove(input: Vector2)
		local node: Node = self.Node
		local reach = Settings.Reach
		local ledge = node.Kind == "Ledge"

		local function shimmy(): boolean
			local edge = self:_pick(node, Vector2.new(input.X, 0), Shimmy.Facing, reach.PerStud, isShimmy)

			if edge then
				self:_beginShimmy(edge)
			end

			return edge ~= nil
		end

		if ledge and input.Y == 0 then
			if shimmy() then return end

			local edge = self:_pick(node, input, reach.Facing, reach.PerStud, function(edge: Edge)
				return edge.Kind == "Reach" and edge.Corner ~= nil and not edge.Corner.Gentle
			end)

			if edge then
				self:_beginStep(edge)
			end

			return
		end

		local diagonal = input.X ~= 0 and input.Y ~= 0

		local function near(edge: Edge): boolean
			return edge.Kind == "Reach" or (edge.Kind == "Shimmy" and not (diagonal and ledge))
		end

		local edge = self:_pick(node, input, reach.Facing, reach.PerStud, near)

		if edge then
			self:_beginStep(edge, diagonal)
			return
		end

		if not diagonal then return end

		if ledge then
			shimmy()
			return
		end

		edge = self:_pick(node, Vector2.new(input.X, 0), reach.Facing, reach.PerStud, near)
			or self:_pick(node, Vector2.new(0, input.Y), reach.Facing, reach.PerStud, near)

		if edge then
			self:_beginStep(edge)
		end
	end

	function ClimbHandler:_beginStep(edge: Edge, alternate: boolean?)
		local node: Node = self.Node
		local x, angle = self:_bearing(node, edge)
		local frame = Step.Duration / Step.Frames
		local settle = (Step.Frames - Step.Travel.To) * frame
		local chained = self.Arrived ~= nil and os.clock() - self.Arrived < settle
		local skip = if chained then math.min(Step.Chain, Step.Travel.From) * frame else 0

		self.Arrived = nil
		self.Move = {
			Kind = "Reach",
			From = node,
			To = edge.To,
			Alpha = 0,
			Length = math.max(edge.Distance, 1e-3),
			Side = if x >= 0 then 1 else -1,
			Clock = skip,
			Begin = Step.Travel.From * frame,
			Time = (Step.Travel.To - Step.Travel.From) * frame,
			Corner = edge.Corner,
			Arc = edge.Arc,
		} :: Move

		self:_setState("Reach")

		local lead: Side = self:_leadHand(x, alternate)

		self:_playStep({
			From = node,
			To = edge.To,
			Lead = lead,
			Started = os.clock() - skip,
			Total = Step.Duration,
			Skip = skip,
			Hands = ClimbHandler.Windows(Step.Hands, Step.Frames),
			Tracks = {},
			Ends = 0,
		} :: Types.Step, self:_stepClips(angle, lead))
	end

	function ClimbHandler:_beginShimmy(edge: Edge)
		local x = self:_bearing(self.Node, edge)
		local square = edge.Corner ~= nil and edge.Corner.Square

		self.Move = {
			Kind = "Shimmy",
			From = self.Node,
			To = edge.To,
			Alpha = 0,
			Length = math.max(edge.Distance, 1e-3),
			Side = if x >= 0 then 1 else -1,
			Speed = Shimmy.Speed * (if square then Settings.Corner.Pace else 1),
			Corner = edge.Corner,
			Arc = edge.Arc,
		} :: Move

		self:_setState("Shimmy")
		self:_endStep()
		self:_endShot()
		self:_shimmyLoop(self.Move)
	end

	function ClimbHandler:_shimmyLoop(move: Move)
		self:_loop(if move.Side > 0 then "ShimmyRight" else "ShimmyLeft", move.To, (move.Speed or 0) / Shimmy.Authored)
	end

	--@ A shimmy stops where the key is let go, not at the next hold. Up or down from there goes by the nearer one
	function ClimbHandler:_rest(input: Vector2)
		local move: Move = self.Move
		local near = if move.Alpha >= 0.5 then move.To else move.From

		if input.Y ~= 0 then
			local from: Node = self.Node
			local short = self:_anchor() - self:_hangPoint(near)

			self.Node, self.Move = near, nil
			self:_startMove(input)

			if self.Move then
				self.SwingOffset += short
				return
			end

			self.Node, self.Move = from, move
		end

		if not move.Rest then
			move.Rest = self:_spot()
		end

		self:_setState("Hang")
		self:_loop("Hang", near)
	end

	--@ The ledge right where the hands are, which on a shimmy is between two holds
	function ClimbHandler:_spot(): Node
		local move: Move? = self.Move
		if not move then return self.Node end
		if move.Rest then return move.Rest end

		local near = if move.Alpha >= 0.5 then move.To else move.From
		if move.Kind ~= "Shimmy" or move.Corner then return near end

		local spot = table.clone(near)
		spot.Position = move.From.Position:Lerp(move.To.Position, move.Alpha)
		spot.Out = move.From.Out + (move.To.Out - move.From.Out) * move.Alpha
		spot.Stand, spot.Fall = nil, nil

		return spot
	end

	--@ Returns the studs a shimmy went past its hold by, so the next one carries on from there
	function ClimbHandler:_stepMove(deltaTime: number, input: Vector2): number
		local move: Move = self.Move

		if move.Kind == "Shimmy" and move.Speed then
			if move.Rest then
				move.Rest = nil
				self:_setState("Shimmy")
				self:_shimmyLoop(move)
			end

			if input.X ~= 0 and math.sign(input.X) ~= move.Side then
				local back = self:_edges(move.To)[move.From]

				if back then
					move.From, move.To = move.To, move.From
					move.Alpha = 1 - move.Alpha
					move.Side = -move.Side
					move.Corner = back.Corner
					self:_shimmyLoop(move)
				end
			end

			local alpha = move.Alpha + move.Speed * deltaTime / move.Length
			move.Alpha = math.min(alpha, 1)

			if alpha < 1 then return 0 end

			self:_arrive(move)

			return (alpha - 1) * move.Length
		end

		local clock = (move.Clock or 0) + deltaTime
		move.Clock = clock
		move.Alpha = math.clamp((clock - (move.Begin or 0)) / math.max(move.Time or 0, 1e-3), 0, 1)

		local cut = move.Cuts ~= nil and clock >= move.Cuts and input.Magnitude > 0
		if not cut and (move.Alpha < 1 or (move.Path and move.Total and clock < move.Total)) then return 0 end

		if cut then
			self.SwingOffset += self:_anchor() - self:_hangPoint(move.To)
		end

		self:_arrive(move)
		self.Arrived = if move.Kind == "Reach" then os.clock() else nil

		return 0
	end

	function ClimbHandler:_arrive(move: Move)
		self.Node = move.To
		self.Move = nil
		self.Arrived = nil
		move.To.Seen = os.clock()
	end
end
