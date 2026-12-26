local Types = require("../Types")

type Node = Types.Node
type Run = Types.Run
type Side = Types.Side

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local WallRun = Settings.WallRun
	local Vault = Settings.Vault
	local Graph = Settings.Graph
	local FLAT = Vector3.new(1, 0, 1)
	local UP = Vector3.yAxis

	local function rightOf(normal: Vector3): Vector3
		return (-normal):Cross(UP).Unit
	end

	--@ Climbing speed with this share of the run used up: it only ever slows
	local function pace(run: Run, share: number): number
		local first, last = WallRun.Speed.First, WallRun.Speed.Last

		return math.sqrt(first * first + (last * last - first * first) * math.clamp(share, 0, 1))
	end

	local function secondsTo(run: Run, rise: number): number
		return 2 * math.min(rise, run.Budget) / (pace(run, 0) + pace(run, rise / run.Budget))
	end

	--@ The foot that drives the leap to a ledge that way
	local function pushing(across: number, up: number): Side
		if math.deg(math.atan2(math.abs(across), up)) < WallRun.Push.Straight then return WallRun.Push.Up end

		return if across < 0 then WallRun.Push.Left else WallRun.Push.Right
	end

	local function plantOf(side: Side): number
		return WallRun.Clip.Plants[side]
	end

	--@ Whether that foot is on the wall and driving at this point of the clip
	local function driving(time: number, side: Side): boolean
		return (time - plantOf(side)) % WallRun.Clip.Length <= WallRun.Push.Lasts
	end

	--@ A wall ahead that goes on up past where the hands would take its top, wide enough to run on and with nothing over it
	function ClimbHandler:_runnable(toward: Vector3, reach: number): RaycastResult?
		local rays = self:_rays()
		local position = self.Root.Position
		local face: RaycastResult? = nil

		for _, height in WallRun.Face.Heights do
			local hit = workspace:Raycast(position + UP * height, toward * reach, rays)
			if not hit or math.abs(hit.Normal.Y) > WallRun.Face.Lean or not self:_climbable(hit.Instance) then return nil end

			face = face or hit
			if math.abs(hit.Distance - (face :: RaycastResult).Distance) > WallRun.Face.Break then return nil end
		end

		local first = face :: RaycastResult
		local normal = (first.Normal * FLAT).Unit
		if -normal:Dot(toward) < WallRun.Face.Facing then return nil end

		for _, side in { -1, 1 } do
			local beside = workspace:Raycast(position + rightOf(normal) * (side * WallRun.Face.Width), toward * (reach + 1), rays)
			if not beside or math.abs(beside.Distance - first.Distance) > WallRun.Face.Break then return nil end
		end

		local foot = first.Position + normal * WallRun.Out
		local at = Vector3.new(foot.X, position.Y, foot.Z)
		if not self:_passes(at, at + UP * WallRun.Face.Clear, normal) then return nil end

		return first
	end

	--@ The way the body was going into the wall, still counted for a moment after the wall stopped it, so a late Space isn't lost
	function ClimbHandler:_rush(toward: Vector3): number
		local speed = self.Root.AssemblyLinearVelocity:Dot(toward)
		local now = os.clock()
		local last = self.Rush

		if speed >= WallRun.From.Speed then
			self.Rush = { Speed = speed, At = now }
			return speed
		end

		return if last and now - last.At <= WallRun.From.Late then last.Speed else speed
	end

	--@ One for each time off the ground, to the same height over it however the wall was come at: walked up to, run at or leapt at
	function ClimbHandler:_runUp(toward: Vector3, airborne: boolean): boolean
		local root: BasePart = self.Root
		local speed = math.max(self:_rush(toward), 0)
		if self.RanUp or (airborne and speed < WallRun.From.Air.Speed) or root.CFrame.LookVector:Dot(toward) < Vault.Auto.Front then return false end

		local from = if airborne then WallRun.From.Air else WallRun.From.Foot
		local face = self:_runnable(toward, from.Near + speed * from.PerStud)
		if not face then return false end

		local risen = if airborne then math.max(root.Position.Y - (self.Floor or root.Position.Y), 0) else 0

		self:_beginRun(face, speed, math.max(WallRun.Rise.Most - risen, WallRun.Rise.Least))

		return true
	end

	function ClimbHandler:_beginRun(face: RaycastResult, speed: number, budget: number)
		local root: BasePart = self.Root
		local normal = (face.Normal * FLAT).Unit
		local velocity = root.AssemblyLinearVelocity
		local right = rightOf(normal)
		local node: Node = self:_node("Hold", root.Position + UP * Settings.Hang.Drop - normal * WallRun.Out, face.Instance :: BasePart, normal, WallRun.Out)

		self:_mount()
		self.RanUp = true
		self.Node = node
		self.Move = nil
		self.Astray = 0
		self.Held = root.Position

		local run: Run = {
			Normal = normal,
			Right = right,
			Speed = math.clamp(velocity.Y, WallRun.Speed.Last, WallRun.Speed.First),
			In = speed,
			Across = velocity:Dot(right),
			Side = 0,
			Risen = 0,
			Budget = budget,
			Started = os.clock(),
			Loose = 0,
			LookAt = 0,
			Barred = {},
		}

		self.Run = run
		self:_setState("Run")
		self:_movers(true)
		self.Align.Responsiveness = WallRun.Responsiveness
		self.Align.Position = root.Position
		self.Orient.CFrame = ClimbHandler.Facing(Vector3.zero, normal)

		self:_readUp(-normal, face.Distance + Settings.Scan.Standoff, run.Budget + Graph.Up + Settings.Hang.Drop)
		run.Goal = self:_goal(run)

		self:_loop("Run", node)

		if self.LoopTrack then
			self.LoopTrack.TimePosition = self:_firstStep(run)
		end
	end

	--@ Where in the clip the run begins: so the right foot is driving when the leap is due, or on whichever foot is in front
	function ClimbHandler:_firstStep(run: Run): number
		local length = WallRun.Clip.Length
		local goal = run.Goal

		if goal then
			local offset = self:_hangPoint(goal) - self.Root.Position
			local across = offset:Dot(run.Right)

			if not self:_straight(run, across, offset.Y) then
				local rise = math.clamp(offset.Y - WallRun.Leap.Best, math.min(WallRun.Leap.Least, run.Budget), run.Budget)

				return (plantOf(pushing(across, offset.Y)) + WallRun.Push.Lasts / 2 - secondsTo(run, rise)) % length
			end
		end

		local character: Model = self.Character
		local left, right = character:FindFirstChild("Left Leg"), character:FindFirstChild("Right Leg")
		if not left or not right or not left:IsA("BasePart") or not right:IsA("BasePart") then return 0 end

		local look = self.Root.CFrame.LookVector
		local ahead: Side = if (left.CFrame.UpVector - right.CFrame.UpVector):Dot(look) < 0 then "Left" else "Right"

		return (plantOf(ahead) - WallRun.Clip.Lead) % length
	end

	--@ Near enough above to be run all the way up to, with no leap
	function ClimbHandler:_straight(run: Run, across: number, up: number): boolean
		return math.abs(across) <= WallRun.Leap.Beside and up <= math.min(WallRun.Leap.Under, run.Budget - run.Risen)
	end

	--@ The ledge to make for: one with room on top before one to hang from, then the highest that what is left of the run and a leap can reach. The side keys pull it their way
	function ClimbHandler:_goal(run: Run): Node?
		local goal = WallRun.Goal
		local position = self.Root.Position
		local most = math.max(run.Budget - run.Risen, 0) + Graph.Up
		local looks = goal.Looks
		local best: Node?, least = nil, math.huge

		for _, node: Node in self:_within(position + UP * (Settings.Hang.Drop + most / 2), most / 2 + goal.Across) do
			if run.Barred[node] or not self:_sound(node) then continue end

			local offset = self:_hangPoint(node) - position
			local across = offset:Dot(run.Right)

			if offset.Y < 0 or offset.Y > most or math.abs(across) > goal.Across or math.abs(offset:Dot(run.Normal)) > goal.Deep then continue end
			if node.Normal:Dot(run.Normal) < goal.Facing then continue end

			if node.Stand == nil and looks > 0 then
				looks -= 1
				self:_stand(node)
			end

			local cost = math.abs(across - run.Side * goal.Pull) * goal.PerAcross - offset.Y * goal.PerUp

			if node.Stand and (node.Fall or 0) <= Vault.Auto.Drop then
				cost -= goal.Top
			end

			if cost < least then
				best, least = node, cost
			end
		end

		return best
	end

	--@ One step up the face: the body is drawn onto it at the speed it came in with, follows its bumps, and stops under anything in the way. Returns whether it is stopped, and whether there is still wall in front
	local function advance(self, run: Run, deltaTime: number): (boolean, boolean)
		local rays = self:_rays()
		local position: Vector3 = self.Held
		local dt = math.min(deltaTime, 1 / 30)
		local reach = WallRun.Out + math.max(run.Gap or math.huge, 0) + WallRun.Follow.Reach
		local near: RaycastResult? = nil

		for _, height in WallRun.Follow.Heights do
			local hit = workspace:Raycast(position + UP * height, -run.Normal * math.min(reach, WallRun.Follow.Most), rays)

			if hit and math.abs(hit.Normal.Y) <= Settings.Wall and (not near or hit.Distance < near.Distance) then
				near = hit
			end
		end

		if near then
			local rate = WallRun.Follow.Rate
			local gap = near.Distance - WallRun.Out
			local flat = (near.Normal * FLAT).Unit

			run.Gap = gap
			run.In += (gap * rate * rate - 2 * rate * run.In) * dt

			if flat:Dot(run.Normal) > Settings.Graph.MergeFacing then
				run.Normal = run.Normal:Lerp(flat, 1 - math.exp(-WallRun.Follow.Turn * dt)).Unit
				run.Right = rightOf(run.Normal)
			end
		else
			run.In = 0
		end

		local coming = math.clamp((run.Gap or 0) / WallRun.Follow.Coming, 0, 1)
		local wanted = pace(run, run.Risen / run.Budget) * (1 - coming * WallRun.Follow.Held)

		run.Speed += (wanted - run.Speed) * (1 - math.exp(-WallRun.Speed.Rate * dt))
		run.Across += (run.Side * WallRun.Speed.Side - run.Across) * (1 - math.exp(-WallRun.Speed.Rate * dt))

		local up = UP * (run.Speed * dt)
		local across = run.Right * (run.Across * dt)
		local margin = UP * WallRun.Follow.Margin
		local blocked = false

		if not self:_passes(position, position + up + across + margin, run.Normal) then
			across, run.Across = Vector3.zero, 0

			if not self:_passes(position, position + up + margin, run.Normal) then
				up, blocked = Vector3.zero, true
			end
		end

		run.Risen += up.Y

		local held = position + up + across - run.Normal * (run.In * dt)

		self.Held = held
		self.Align.Position = held
		self.Orient.CFrame = ClimbHandler.Facing(Vector3.zero, run.Normal)

		local node: Node = self.Node
		node.Position = held + UP * Settings.Hang.Drop - run.Normal * WallRun.Out
		node.Normal, node.Right = run.Normal, run.Right

		return blocked, near ~= nil
	end

	--@ Whether the wall's top is at this height above the root or lower
	local function topped(self, run: Run, height: number): boolean
		local hit = workspace:Raycast(self.Root.Position + UP * height, -run.Normal * (WallRun.Out + math.max(run.Gap or 0, 0) + Settings.Scan.Lip), self:_rays())

		return hit == nil or hit.Normal.Y > Settings.Top
	end

	--@ Straight over the top with the hands barely touching it: the vault's clip is joined where the body already is in it
	local function over(self, run: Run): boolean
		local node: Node? = self:_wall(-run.Normal, WallRun.Out + WallRun.Follow.Reach, Vault.High)
		if not node or ((node.Fall or 0) > Vault.Auto.Drop and not self:_leaping()) then return false end

		self.Came = -run.Normal * WallRun.Onward

		return self:_beginPullUp(node)
	end

	local function hang(self, run: Run): boolean
		local node: Node? = self:_catchable(-run.Normal)
		if not node then return false end

		local velocity = self.Root.AssemblyLinearVelocity

		self:_attach(node, velocity)
		self:_give(velocity.Magnitude)

		return true
	end

	--@ Off the wall to the ledge, with the leap's own clip joined at the speed the run has
	local function leap(self, run: Run, goal: Node): boolean
		local node: Node = self.Node
		node.Speed = run.Speed

		local edge: Types.Edge? = self:_edge(node, goal)
		local _, angle = 0, 180

		if edge then
			_, angle = self:_bearing(node, edge)
		end

		if not edge or angle >= Settings.Dyno.Side.From or not self:_flies(node, edge) then
			run.Barred[goal] = true
			run.Goal = nil
			return false
		end

		self:_dyno(edge)

		if self.State ~= "Dyno" then return false end

		self.Flight.Onward = true

		return true
	end

	--@ Whether now is the moment for that leap: in range, and on the drive of the foot its clip leaves from. Close to the ledge either foot will do
	local function due(self, run: Run, goal: Node, spent: boolean): boolean
		local config = WallRun.Leap
		local offset = self:_hangPoint(goal) - self.Root.Position
		local across, up = offset:Dot(run.Right), offset.Y
		if up < config.Short or up > Graph.Up then return false end

		if spent then return true end
		if self:_straight(run, across, up) then return false end

		local pressed: number? = self.LeapAt
		if pressed and pressed - run.Started > config.Fresh then return true end

		if up > config.Best + config.Early or os.clock() - run.Started < config.After then return false end

		local track: AnimationTrack? = self.LoopTrack
		if not track then return true end

		local side = pushing(across, up)
		local time = track.TimePosition

		return driving(time, side) or (up <= config.Either and driving(time, if side == "Left" then "Right" else "Left"))
	end

	function ClimbHandler:_stepRun(deltaTime: number)
		local run: Run = self.Run

		if not self:_firm(self.Node) or self:_taken(deltaTime) then
			self:_fall()
			return
		end

		local toward: Vector3? = self:_toward()
		local side = if toward then toward:Dot(run.Right) else 0
		local held = toward ~= nil and -toward:Dot(run.Normal) >= WallRun.Held

		run.Side = if math.abs(side) > WallRun.Held then side else 0
		run.Loose = if held then 0 else run.Loose + deltaTime

		local blocked, wall = advance(self, run, deltaTime)
		local spent = blocked or not wall or run.Risen >= run.Budget or run.Loose > WallRun.Release
		local now = os.clock()

		if topped(self, run, if spent then Vault.High else WallRun.Crest) and ((held and over(self, run)) or hang(self, run)) then return end

		if now >= run.LookAt then
			run.LookAt = now + WallRun.Goal.Interval
			run.Goal = self:_goal(run)
		end

		local goal = run.Goal

		if goal and held then
			local past = self.Root.Position.Y - self:_hangPoint(goal).Y

			if past >= (if goal.Stand then WallRun.Past else 0) and hang(self, run) then return end
			if due(self, run, goal, spent) and leap(self, run, goal) then return end
		end

		if not spent then return end
		if hang(self, run) then return end

		if goal and run.Goal == nil and held then
			run.Goal = self:_goal(run)
			if run.Goal and due(self, run, run.Goal, true) and leap(self, run, run.Goal) then return end
		end

		self:_fall()
		self.Root.AssemblyLinearVelocity = UP * run.Speed + run.Normal * WallRun.Off
	end
end
