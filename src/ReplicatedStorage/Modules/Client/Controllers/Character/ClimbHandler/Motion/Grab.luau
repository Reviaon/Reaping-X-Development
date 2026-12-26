local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")
local Types = require("../Types")

type Node = Types.Node

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Catch = Settings.Catch
	local FLAT = Vector3.new(1, 0, 1)
	local UP = Vector3.yAxis

	--@ The way a ledge is wanted: where the keys point, or for a crouched body that has just stepped off an edge, back at the edge
	function ClimbHandler:_toward(): Vector3?
		local character: Model = self.Character

		if character:GetAttribute("IsCrouching") then
			local away = self.Root.AssemblyLinearVelocity * FLAT

			return if away.Magnitude > 1 then -away.Unit else nil
		end

		local wish = (self.Controller:Get("MoveWish") or self.Humanoid.MoveDirection) * FLAT

		return if wish.Magnitude > 0.1 then wish.Unit else nil
	end

	--@ With no key held, the way a falling body would throw its hands out. A key held any other way is a choice, and so is having let go: those are left alone
	function ClimbHandler:_reaching(fall: number): Vector3?
		if fall < Catch.Bare or self.Released or self.Character:GetAttribute("IsCrouching") then return nil end

		local root: BasePart = self.Root
		local drift = root.AssemblyLinearVelocity * FLAT
		if drift.Magnitude >= Catch.Drift then return drift.Unit end

		local ahead = root.CFrame.LookVector * FLAT

		return if ahead.Magnitude > 1e-3 then ahead.Unit else nil
	end

	--@ `passed` is how far a falling body came down this frame: a lip that went by above the hands within it still counts
	function ClimbHandler:_catchable(toward: Vector3, passed: number?): Node?
		local root: BasePart = self.Root
		local lost: Node? = if os.clock() < (self.LostUntil or 0) then self.Lost else nil
		local best: Node?, least = nil, math.huge

		local high = Catch.High + (passed or 0)
		local low = if self:_heavy() then Catch.Weight.Low else Catch.Low

		for _, node in self:_within(root.Position + UP * Settings.Hang.Drop, high) do
			local offset = node.Position - root.Position
			local across = (offset * FLAT).Magnitude

			if not self:_sound(node) or node == lost or offset.Y < low or offset.Y > high or across > Catch.Across then continue end
			if -node.Normal:Dot(toward) < Catch.Facing then continue end

			local cost = across + math.abs(offset.Y - Settings.Hang.Drop)
			if cost >= least or not self:_passes(root.Position, self:_hangPoint(node), node.Normal) then continue end

			best, least = node, cost
		end

		return best
	end

	function ClimbHandler:_watch(deltaTime: number)
		local humanoid: Humanoid = self.Humanoid

		if humanoid.FloorMaterial ~= Enum.Material.Air or os.clock() < (self.NoCatchUntil or 0) or not self:_allowed() then
			if #self.Queue > 0 or self.Reading then
				self:_forgetQueue()
			end

			return
		end

		local rise = self.Root.AssemblyLinearVelocity.Y
		self:_fell(-rise)

		local toward = self:_toward() or self:_reaching(-rise)
		if not toward then return end

		self:_seedAir(toward)
		self:_drain()

		local heavy = self:_heavy()

		if not heavy and rise > -Settings.WallRun.From.Fall and self:_runUp(toward, true) then return end

		local fallen = FallLibrary.Of(heavy or -rise)
		if rise > Catch.Rise or fallen > Catch.Fallen or (not heavy and self:_overAir(toward, rise)) then return end

		if heavy then
			self:_brace(toward, heavy)
		end

		local passed = math.max(-rise, 0) * math.min(deltaTime, 1 / 20)
		local node: Node? = self:_catchable(toward, passed)

		if not node and self:_touch(toward) then
			node = self:_catchable(toward, passed)
		end

		if not node then return end

		local fell = (heavy or 0) > Catch.Bare

		self:Start(node, self:_leaping() and not fell and not self.Character:GetAttribute("IsCrouching"), heavy)
	end

	function ClimbHandler:_ladder()
		local now = os.clock()
		if now < (self.LadderAt or 0) then return end

		local ladder = Settings.Ladder
		self.LadderAt = now + ladder.Interval

		local humanoid: Humanoid = self.Humanoid
		if humanoid:GetState() == Enum.HumanoidStateType.Climbing then return end

		local root: BasePart = self.Root
		local wish = (self.Controller:Get("MoveWish") or humanoid.MoveDirection) * FLAT
		local near = false

		if wish.Magnitude > 0.1 then
			for _, height in ladder.Heights do
				local hit = workspace:Raycast(root.Position + UP * height, wish.Unit * ladder.Reach, self:_rays())
				near = near or (hit ~= nil and hit.Instance:IsA("TrussPart"))
			end
		end

		if near ~= self.OnLadder then
			self.OnLadder = near
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, near)
		end
	end

	--@ Patches still waiting when the ground comes were never looked at, so they must be findable again
	function ClimbHandler:_forgetQueue()
		if self.Reading then
			table.insert(self.Queue, self.Reading.Patch)
			self.Reading = nil
		end

		for _, patch: Types.Patch in self.Queue do
			self.Patches[patch.Key] = nil
		end

		table.clear(self.Queue)
	end

	--@ Torn off, or the hold is gone: the body keeps its speed and may still catch something lower
	function ClimbHandler:_fall()
		self.Lost = self.Node
		self.LostUntil = os.clock() + Catch.Lockout
		self:Stop()
	end

	--@ Done on the next step, so whatever else the key does still sees a climber and leaves it alone
	function ClimbHandler:LetGo()
		self.Dropping = self.Active
	end

	--@ Down, pressed on a hold with none below it, is the way off. Held since before, it may only have been climbing down to here
	function ClimbHandler:_sink(input: Vector2, deltaTime: number)
		local resting = (not self.Move or self.Move.Rest ~= nil) and not self:_stepping()

		if input.Y >= 0 then
			self.Eased = true
		elseif not resting then
			self.Eased = false
		end

		if input.Y >= 0 or input.X ~= 0 or not resting or not self.Eased or self.Reading or #self.Queue > 0 then
			self.Sinking = 0
			return
		end

		self.Sinking += deltaTime

		if self.Sinking >= Settings.Sink then
			self:LetGo()
		end
	end

	function ClimbHandler:_drop()
		self:Stop()
		self.Released = true
		self.NoCatchUntil = os.clock() + Catch.LetGo
	end
end
