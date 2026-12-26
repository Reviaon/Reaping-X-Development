local UserInputService = game:GetService("UserInputService")

local RootMotion = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/RootMotion")
local Types = require("../Types")

type Node = Types.Node
type Move = Types.Move

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local PullUp = Settings.PullUp
	local Vault = Settings.Vault
	local FLAT = Vector3.new(1, 0, 1)
	local UP = Vector3.yAxis

	function ClimbHandler:_leaping(): boolean
		if self.Humanoid.Jump then return true end

		for _, key in Settings.Leap do
			if UserInputService:IsKeyDown(key) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, key) then return true end
		end

		return false
	end

	function ClimbHandler:_spend(held: boolean)
		if held == (self.Spent == true) then return end

		self.Spent = held

		local statuses = self.Controller.StatusService

		if held then
			statuses:SetStatus(self.Character, Settings.SpentStatus, true, nil, "ClimbHandler")
		else
			statuses:RemoveStatus(self.Character, Settings.SpentStatus, "ClimbHandler")
		end
	end

	--@ The wall in front that can be gone over from here, as a hold of its own, with how far its face is and at what height that was read. The graph knows nothing of it
	function ClimbHandler:_wall(toward: Vector3, reach: number, high: number): (Node?, number, number)
		local root: BasePart = self.Root
		local rays = self:_rays()
		local failed: number? = nil

		for _, height in Vault.Heights do
			local hit = workspace:Raycast(root.Position + UP * height, toward * reach, rays)
			if not hit or math.abs(hit.Normal.Y) > Settings.Wall or not self:_climbable(hit.Instance) then continue end

			local flat = (hit.Normal * FLAT).Unit
			if -flat:Dot(toward) < Settings.Catch.Facing then continue end

			for _, inset in Settings.Scan.Insets do
				local over = Vector3.new(hit.Position.X, root.Position.Y + high, hit.Position.Z) - flat * inset
				local top = workspace:Raycast(over, -UP * (high - Vault.Low), rays)
				if not top or top.Normal.Y <= Settings.Top or not self:_climbable(top.Instance) then continue end
				if failed and math.abs(top.Position.Y - failed) < 0.05 then continue end

				local under = Vector3.new(hit.Position.X, top.Position.Y - Settings.Scan.Under, hit.Position.Z)
				local edge = workspace:Raycast(under + flat, -flat * (1 + inset), rays)
				local face = if edge and math.abs(edge.Normal.Y) <= Settings.Wall then edge.Position else hit.Position
				local node: Node = self:_node("Ledge", Vector3.new(face.X, top.Position.Y, face.Z), top.Instance :: BasePart, flat, Settings.Hang.Outs[1])

				node.Low = root.Position.Y
				if self:_stand(node) then return node, hit.Distance, height end

				failed = top.Position.Y
			end
		end

		return nil, 0, 0
	end

	--@ Space on foot: over whatever is in front, however far down the other side, or up what is too tall for that
	function ClimbHandler:_vault()
		if self.Active or self.Spent or self.Humanoid.FloorMaterial == Enum.Material.Air or os.clock() < (self.NoCatchUntil or 0) then return end
		if self.Character:GetAttribute("IsCrouching") or not self:_allowed() then return end

		local toward = self:_toward()
		local node: Node? = if toward then self:_wall(toward, Vault.Reach, Vault.High) else nil

		if node then
			self:Start(node, true)
		elseif toward then
			self:_runUp(toward, false)
		end
	end

	--@ Over the top from a hang, right where the hands are, or from the nearest hold if there is no room just there. `most` is how far down behind it the ground may be
	function ClimbHandler:_over(most: number?): boolean
		local move: Move? = self.Move
		local near: Node = if not move then self.Node elseif move.Alpha >= 0.5 then move.To else move.From

		for _, node: Node in { self:_spot(), near } do
			if self:_stand(node) and (node.Fall or 0) <= (most or math.huge) then return self:_beginPullUp(node) end
		end

		return false
	end

	--@ Out of a run up the wall, on over the top in one go while the key into it is still held. Let go of, it hangs
	function ClimbHandler:_onward(node: Node)
		local toward: Vector3? = self:_toward()
		if not toward or -toward:Dot(node.Normal) < Settings.WallRun.Held then return end

		self.Came = -node.Normal * Settings.WallRun.Onward
		self:_over(if self:_leaping() then nil else Vault.Auto.Drop)
	end

	--@ When the clip's body is as far up as this one already is
	local function joining(path: RootMotion.Path, rise: number): number
		for index, height in path.Y do
			if height >= rise then return if rise <= 0 then 0 else path.T[index] end
		end

		return 0
	end

	function ClimbHandler:_beginPullUp(node: Node): boolean
		local stand: Vector3? = self:_stand(node)
		local track = if stand then self:_shot(PullUp.Clip, PullUp.Rate) else nil
		if not stand or not track then return false end

		local path = self:_path(PullUp.Path)
		local begun = joining(path, self.Root.Position.Y - self:_hangPoint(node).Y)
		local hang = ClimbHandler.Facing(self:_hangPoint(node), node.Normal)
		local mover = self.Climb:Add(RootMotion.new(self.Root, path, ClimbHandler.Facing(stand, node.Normal), hang))

		self:_endStep()
		self.Node = node
		self.Move = nil
		self.Run = nil
		self:_movers(false)
		self:_setState("PullUp")

		track.TimePosition = begun
		mover:Play(track)

		self.PullUp = { Mover = mover, Track = track, Until = os.clock() + (path.Length - begun) / PullUp.Rate + PullUp.Spare }

		return true
	end

	function ClimbHandler:_stepPullUp()
		if not self:_firm(self.Node) or self.Root.Anchored then
			self:_fall()
			return
		end

		local pull = self.PullUp
		local walking = pull.Track.TimePosition >= PullUp.Leave and self:_input().Magnitude > 0

		if pull.Mover.Playing and os.clock() < pull.Until and not walking then return end

		local root: BasePart = self.Root
		local over = -self.Node.Normal
		local toward = self:_toward()
		local onward = walking and toward ~= nil and toward:Dot(over) > 0
		local kept = if onward then math.max(self.Came:Dot(over), 0) * PullUp.Carry else 0

		self:_spend(self:_leaping())
		self:Stop(false, Enum.HumanoidStateType.Running)

		if kept > 0 then
			root.AssemblyLinearVelocity = over * kept
		end

		self.NoCatchUntil = os.clock() + PullUp.Again
	end
end
