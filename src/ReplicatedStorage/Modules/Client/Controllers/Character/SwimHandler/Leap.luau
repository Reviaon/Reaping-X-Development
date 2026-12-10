local Types = require("./Types")

return function(SwimHandler)
	local flat = SwimHandler.Flat

	local GROUNDED = {
		[Enum.HumanoidStateType.Landed] = true,
		[Enum.HumanoidStateType.Running] = true,
		[Enum.HumanoidStateType.RunningNoPhysics] = true,
		[Enum.HumanoidStateType.Seated] = true,
		[Enum.HumanoidStateType.Dead] = true,
	}

	function SwimHandler:_leaping(): boolean
		local untilAt = self.LeapUntil
		if not untilAt then return false end

		if os.clock() < untilAt and self.Root.AssemblyLinearVelocity.Y > 0 then
			return true
		end

		self.LeapUntil = nil
		return false
	end

	function SwimHandler:_forward(move: Vector3, sprint: boolean): Vector3?
		local root = self.Root
		local ahead = flat(root.CFrame.LookVector)

		if not sprint or move.Magnitude <= self.Settings.MoveThreshold or ahead.Magnitude < 1e-3 then return nil end
		if move.Unit:Dot(ahead.Unit) < self.Settings.DiveLeap.Ahead then return nil end

		return move.Unit
	end

	function SwimHandler:Leap(move: Vector3?, sprint: boolean?): boolean
		if not self.Active or self.Mode ~= "Surface" then return false end

		local settings = self.Settings
		local root, humanoid = self.Root, self.Humanoid
		local carried = root.AssemblyLinearVelocity
		local heading = if move then self:_forward(move, sprint == true) else nil

		self.LeapUntil = os.clock() + settings.LeapGrace
		self:Stop()

		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

		if heading then
			local leap = settings.DiveLeap

			root.CFrame = CFrame.lookAt(root.Position, root.Position + heading)
			root.AssemblyLinearVelocity = heading * leap.Speed + Vector3.yAxis * leap.Rise
			self:_takeOff(leap)
		else
			root.AssemblyLinearVelocity = Vector3.new(carried.X, settings.LeapSpeed, carried.Z)
		end

		return true
	end

	function SwimHandler:_takeOff(leap: Types.DiveLeap)
		local roles = leap.Roles
		self.Rng = self.Rng or Random.new()

		local role = roles[self.Rng:NextInteger(1, #roles)]
		local track = self:_track(role)
		if not track then return end

		local airtime = 2 * leap.Rise / math.max(workspace.Gravity, 1)
		local span = leap.EntryAt - leap.StartAt

		if track.IsPlaying then
			track:Stop(0)
		end

		track.Priority = leap.Priority
		track.Looped = false
		track:Play(leap.Fade)
		track.TimePosition = leap.StartAt
		track:AdjustSpeed(if airtime > 0 then span / airtime else 1)

		self.Flight = {
			Track = track,
			Began = os.clock(),
		}

		self.LeanFade = 1
		self.LeanReleasing = false
		self.LeanPitch = self.LeanPitch or 0
		self.LeanYaw = self.LeanYaw or 0
		self.LeanRoll = self.LeanRoll or 0
	end

	function SwimHandler:_land(fade: number?)
		local flight: Types.Flight? = self.Flight
		if not flight then return end

		self.Flight = nil

		if flight.Track.IsPlaying then
			flight.Track:Stop(fade or self.Settings.DiveLeap.EndFade)
		end
	end

	function SwimHandler:_flight()
		local flight: Types.Flight? = self.Flight
		if not flight then return end

		local humanoid = self.Humanoid
		local leap = self.Settings.DiveLeap

		if not humanoid or humanoid.Health <= 0 or GROUNDED[humanoid:GetState()] or os.clock() - flight.Began > leap.MaxAirtime then
			self:_land()
		end
	end

	function SwimHandler:_flightTilt(): number?
		local flight: Types.Flight? = self.Flight
		local joint, root = self.RootJoint, self.Root
		if not flight or not joint or not root then return nil end

		local leap = self.Settings.DiveLeap
		local velocity = root.AssemblyLinearVelocity
		local ahead = velocity:Dot(flat(root.CFrame.LookVector).Unit)
		local path = math.deg(math.atan2(-velocity.Y, math.max(ahead, 1e-3)))
		local wanted = 90 + path

		local base = self.BaseC0 or joint.C0
		local posed = base.Rotation * joint.Transform.Rotation * joint.C1.Rotation:Inverse()
		local up = posed.UpVector
		local shown = math.deg(math.atan2(-up.Z, up.Y))

		return math.rad(-math.clamp(wanted - shown, -leap.BackTilt, leap.MaxTilt))
	end
end
