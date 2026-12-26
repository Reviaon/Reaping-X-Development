local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Types = require("../Types")

type Node = Types.Node
type Move = Types.Move

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local UP = Vector3.yAxis
	local GIVEN = math.sqrt(2 * workspace.Gravity * Settings.Catch.Fallen) --@ Studs/s of the hardest catch there is

	local function onPlane(vector: Vector3, normal: Vector3): Vector3
		return vector - normal * vector:Dot(normal)
	end

	local function facing(position: Vector3, normal: Vector3): CFrame
		return CFrame.lookAt(position, position - normal)
	end

	ClimbHandler.Facing = facing

	local function sampled(curve: { number }, share: number): number
		local at = math.clamp(share, 0, 1) * (#curve - 1) + 1
		local index = math.floor(at)
		local after = math.min(index + 1, #curve)

		return curve[index] + (curve[after] - curve[index]) * (at - index)
	end

	function ClimbHandler:_hangPoint(node: Node): Vector3
		return node.Position + node.Normal * node.Out - UP * Settings.Hang.Drop
	end

	function ClimbHandler:_target(): Node?
		return (self.Move and self.Move.To) or (self.Flight and self.Flight.Target) or (self.Run and self.Run.Goal) or nil
	end

	--@ A ledge with no wall under it, so the legs swing free
	function ClimbHandler:_free(node: Node): boolean
		if node.Overhang == nil then
			local over = Settings.Hang.Overhang
			local from = self:_hangPoint(node) - UP * over.Drop + node.Normal * over.Back

			node.Overhang = workspace:Raycast(from, -node.Normal * (over.Back + node.Out + over.Depth), self:_rays()) == nil
		end

		return node.Overhang == true
	end

	function ClimbHandler:_build()
		local mover = Settings.Mover
		local root: BasePart = self.Root

		local attachment = self.Climb:Add(Instance.new("Attachment"))
		attachment.Name = "@climb"
		attachment.Parent = root

		local align = self.Climb:Add(Instance.new("AlignPosition"))
		align.Name = "@climb_position"
		align.Mode = Enum.PositionAlignmentMode.OneAttachment
		align.Attachment0 = attachment
		align.MaxForce = mover.Force
		align.MaxVelocity = math.huge
		align.Responsiveness = mover.Responsiveness
		align.Position = root.Position
		align.Parent = root

		local orient = self.Climb:Add(Instance.new("AlignOrientation"))
		orient.Name = "@climb_facing"
		orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
		orient.Attachment0 = attachment
		orient.MaxTorque = mover.Torque
		orient.Responsiveness = mover.Turn
		orient.CFrame = root.CFrame.Rotation
		orient.Parent = root

		self.Align = align
		self.Orient = orient
		self:_ghost()
	end

	--@ The rock stops pushing for as long as the climb lasts. The humanoid turns its parts solid again as it likes, so it is said every step
	function ClimbHandler:_ghost()
		local solid: { BasePart } = {}

		for _, part in self.Character:GetChildren() do
			if part:IsA("BasePart") and part.CanCollide then
				table.insert(solid, part)
			end
		end

		self.Solid = solid

		self.Climb:Connect(RunService.PreSimulation, function()
			for _, part in solid do
				part.CanCollide = false
			end
		end)
	end

	function ClimbHandler:_unghost()
		self:_comeClear()

		for _, part: BasePart in self.Solid do
			part.CanCollide = true
		end
	end

	function ClimbHandler:_movers(on: boolean)
		self.Align.Enabled = on
		self.Orient.Enabled = on
	end

	--@ Onto a hold from wherever the body is and at the speed it came in with; it swings in to the face, and what is left dies under the hands
	function ClimbHandler:_attach(node: Node, velocity: Vector3)
		local position = self.Root.Position
		local normal = node.Normal

		self.Node = node
		self.Move = nil
		self.Flight = nil
		self.PullUp = nil
		self.Run = nil
		node.Seen = os.clock()
		self.Came = Vector3.zero

		self:_endStep()

		self.SwingOffset = position - self:_hangPoint(node)
		self.SwingVelocity = onPlane(velocity, normal) * Settings.Swing.Keep + normal * math.min(velocity:Dot(normal), 0)
		self.Held = position
		self.Astray = 0
		self.Rising = 0

		self:_movers(true)
		self.Align.Position = position
		self.Orient.CFrame = facing(Vector3.zero, normal)

		self:_setState("Hang")
		self:_loop("Hang", node)
	end

	function ClimbHandler:_anchor(): (Vector3, Vector3)
		local move: Move? = self.Move
		if not move then return self:_hangPoint(self.Node), self.Node.Normal end

		local from, to = move.From, move.To
		local alpha, out, side = move.Alpha, 0, 0

		if move.Kind == "Lunge" and move.Path and move.Clock and move.Total then
			local limits = Settings.Lunge.Out
			local share = move.Clock / move.Total

			alpha = sampled(move.Path.Along, share)
			out = sampled(move.Path.Out, share) * math.clamp(move.Length / move.Path.Distance, limits.Min, limits.Max)
			side = sampled(move.Path.Side, share) * move.Length
		elseif move.Kind ~= "Shimmy" then
			alpha = TweenService:GetValue(alpha, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			out = math.sin(alpha * math.pi) * (if move.Kind == "Lunge" then Settings.Lunge.Arc else Settings.Step.Arc)
		end

		local position, normal = self:_between(from, to, move.Corner, alpha, out + ClimbHandler.Swung(alpha, move.Arc))
		local across = to.Position - from.Position

		if side ~= 0 and across.Magnitude > 1e-3 then
			position += across.Unit:Cross(normal) * side
		end

		return position, normal
	end

	--@ What is left of the swing, a step on. It dies faster toward the face than along it, and stops at the face
	function ClimbHandler:_swing(normal: Vector3, deltaTime: number)
		local swing = Settings.Swing
		local step = math.min(deltaTime, 1 / 30)
		local offset: Vector3, velocity: Vector3 = self.SwingOffset, self.SwingVelocity
		local out, outward = normal * offset:Dot(normal), normal * velocity:Dot(normal)
		local along, sideways = offset - out, velocity - outward

		velocity -= (along * swing.Along.Stiffness + sideways * swing.Along.Damping) * step
		velocity -= (out * swing.Out.Stiffness + outward * swing.Out.Damping) * step
		offset += velocity * step

		if offset:Dot(normal) < 0 then
			velocity -= normal * math.min(velocity:Dot(normal), 0)
		end

		self.SwingOffset, self.SwingVelocity = offset, velocity
	end

	--@ Where the body is held never jumps: what a change of hold leaves over is swung through
	function ClimbHandler:_hold(anchor: Vector3, normal: Vector3, deltaTime: number)
		local short = self.Held - anchor - self.SwingOffset

		if short.Magnitude > Settings.Mover.Most * deltaTime then
			self.SwingOffset += short
		end

		self.Held = anchor + self.SwingOffset
		self.Align.Responsiveness = if self.Move and self.Move.Path then Settings.Mover.Path else Settings.Mover.Responsiveness
		self.Align.Position = self.Held
		self.Orient.CFrame = facing(Vector3.zero, normal)
	end

	--@ Something else has moved the body: a teleport, a scene, a rider
	function ClimbHandler:_taken(deltaTime: number): boolean
		local lost = Settings.Mover.Lost

		self.Astray = if (self.Root.Position - self.Held).Magnitude > lost.Studs then self.Astray + deltaTime else 0

		return self.Root.Anchored or self.Astray > lost.After
	end

	function ClimbHandler:_stepHang(deltaTime: number)
		local node: Node = self.Node
		local target: Node? = self:_target()

		if not self:_solid(node) or (target and not self:_solid(target)) or self:_taken(deltaTime) then
			self:_fall()
			return
		end

		node.Seen = os.clock()

		if self:_tryLeap() and (self.State == "Dyno" or self.State == "PullUp") then return end

		local input: Vector2 = self:_input()

		if self.Move and self.Move.Kind == "Shimmy" and input.X == 0 and not self.Move.Corner then
			self:_rest(input)
		elseif self.Move then
			local shimmied = self.Move.Kind == "Shimmy"
			local over = self:_stepMove(deltaTime, input)

			if shimmied and not self.Move and input.Magnitude > 0 then
				self:_startMove(input)

				if self.Move and self.Move.Kind == "Shimmy" then
					self.Move.Alpha = math.min(over / self.Move.Length, 1)
				end
			end
		elseif input.Magnitude > 0 then
			self:_startMove(input)
		end

		if (not self.Move or self.Move.Rest) and input.Y < 0 and self:_grounded() then
			self:LetGo()
			return
		end

		self:_sink(input, deltaTime)

		if self:_rise(input, deltaTime) then return end

		if not self.Move and not self:_stepping() then
			self:_setState("Hang")
			self:_loop("Hang", self.Node)
		end

		local anchor, normal = self:_anchor()

		self:_swing(normal, deltaTime)
		self:_hold(anchor, normal, deltaTime)
	end

	function ClimbHandler:_grounded(): boolean
		local hit = workspace:Raycast(self.Root.Position, -UP * Settings.Hang.Floor, self:_rays())

		return hit ~= nil and hit.Normal.Y > Settings.Top
	end

	function ClimbHandler:_give(speed: number)
		local camera = Jloader.GetHandler("CameraHandler")
		local share = math.clamp(speed / GIVEN, 0, 1)

		if camera and share > 0.1 then
			camera:Dip(Settings.Catch.Give * share)
		end
	end
end
