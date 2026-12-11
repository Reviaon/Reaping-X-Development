local Jloader = require("@game/ReplicatedStorage/JLoader")
local Types = require("../Types")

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

	function SwimHandler:_leapHeading(move: Vector3, sprint: boolean): Vector3?
		local level = flat(move)
		if not sprint or level.Magnitude <= self.Settings.MoveThreshold then return nil end

		return level.Unit
	end

	function SwimHandler:Leap(move: Vector3?, sprint: boolean?): boolean
		if not self.Active or self.Mode ~= "Surface" then return false end

		local settings = self.Settings
		local root, humanoid = self.Root, self.Humanoid
		local carried = root.AssemblyLinearVelocity
		local heading = if move then self:_leapHeading(move, sprint == true) else nil
		local walled = heading ~= nil and self:_blocked(heading)

		self.LeapUntil = os.clock() + settings.LeapGrace
		self:_exitSplash(heading)
		self:Stop()

		if not heading then
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			root.AssemblyLinearVelocity = Vector3.new(carried.X, settings.LeapSpeed, carried.Z)
			return true
		end

		local leap = settings.DiveLeap
		local launch = if walled then Vector3.yAxis * leap.Rise else heading * leap.Speed + Vector3.yAxis * leap.Rise
		local landing = if walled then nil else self:_arc(root.Position, launch, leap.MaxAirtime)

		root.CFrame = CFrame.lookAt(root.Position, root.Position + heading)

		if landing and landing.Kind == "Water" then
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			root.AssemblyLinearVelocity = launch
			self:_takeOff(leap, landing.Time)
		else
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			root.AssemblyLinearVelocity = launch
			local rolls = Jloader.GetHandler(settings.RollHandler)

			if rolls then
				rolls:Arm(heading)
			end
		end

		return true
	end

	function SwimHandler:_takeOff(leap: Types.DiveLeap, airtime: number)
		local roles = leap.Roles
		self.Rng = self.Rng or Random.new()

		local role = roles[self.Rng:NextInteger(1, #roles)]
		local track = self:_track(role)
		if not track then return end

		local span = leap.EntryAt - leap.StartAt

		if track.IsPlaying then
			track:Stop(0)
		end

		track.Priority = leap.Priority
		track.Looped = false
		track:Play(leap.Fade)
		track.TimePosition = leap.StartAt
		track:AdjustSpeed(if airtime > 0 then span / airtime else 1)

		local now = os.clock()

		self.Flight = {
			Track = track,
			Began = now,
			Checked = now,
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
		if not flight or self.Active then return end

		local humanoid = self.Humanoid
		local leap = self.Settings.DiveLeap

		local now = os.clock()
		local elapsed = now - flight.Began

		if not humanoid or humanoid.Health <= 0 or GROUNDED[humanoid:GetState()] or elapsed > leap.MaxAirtime then
			self:_land()
			return
		end

		if now - flight.Checked < leap.Recheck then return end

		flight.Checked = now

		local root = self.Root
		local landing = root and self:_arc(root.Position, root.AssemblyLinearVelocity, math.max(leap.MaxAirtime - elapsed, self.Settings.Arc.Step))

		if landing and landing.Kind ~= "Water" then
			self:_land()
		end
	end

	function SwimHandler:_dolphin(flight: Types.Flight)
		local under = self.Settings.DiveLeap.Under
		local root = self.Root
		local level = flat(root.AssemblyLinearVelocity)
		local track = flight.Track
		local now = os.clock()

		self.Dolphin = {
			Began = now,
			Direction = if level.Magnitude > 1e-3 then level.Unit else flat(root.CFrame.LookVector).Unit,
		}

		self.Stroke = nil
		self.Held = nil
		self.HeldUntil = nil
		self.HeldMoving = nil

		local velocity = self.Velocity

		if velocity then
			local carried = velocity.VectorVelocity
			velocity.VectorVelocity = Vector3.new(carried.X, math.max(carried.Y, -under.EntrySink), carried.Z)
		end

		if track.IsPlaying and track.Length > 0 then
			local left = math.max(under.ClipEnd - track.TimePosition, 0.05)
			track:AdjustSpeed(left / under.Duration)
		end
	end

	function SwimHandler:_surfaceDolphin()
		self.Dolphin = nil
		self:_land()

		if self.Mode == "Diving" then
			self:_setMode("Surface")
		end
	end

	function SwimHandler:_dolphinStep(deltaTime: number, depth: number, sprint: boolean, move: Vector3)
		local settings = self.Settings
		local under = settings.DiveLeap.Under
		local dolphin: Types.Dolphin = self.Dolphin
		local velocity = self.Velocity
		local elapsed = os.clock() - dolphin.Began
		local rising = elapsed >= under.Duration / 2

		if rising and depth < settings.HeadHeight then
			self:_surfaceDolphin()
			return
		end

		if elapsed >= under.Break and move.Magnitude > settings.MoveThreshold then
			self:_surfaceDolphin()
			return
		end

		if elapsed > under.MaxTime then
			self.Dolphin = nil
			self:_land()
			return
		end

		local direction = dolphin.Direction

		if self:_blocked(direction) then
			direction = Vector3.zero
		end

		local pace = if sprint then settings.DivingSprint else settings.DivingSpeed
		local climb = if elapsed < under.Duration then -under.DipSpeed * math.cos(math.pi * elapsed / under.Duration) else under.DipSpeed
		local target = direction * pace + Vector3.yAxis * climb
		local closed = velocity.VectorVelocity:Lerp(target, 1 - math.exp(-under.Brake * deltaTime))
		local allowed = self:_descentAllowed()

		if allowed and closed.Y < -allowed then
			closed = Vector3.new(closed.X, -allowed, closed.Z)
		end

		velocity.VectorVelocity = closed

		if self.Facing and dolphin.Direction.Magnitude > 1e-3 then
			self.Facing.CFrame = CFrame.lookAt(Vector3.zero, dolphin.Direction)
		end

		self.LeanWanted = false
		self:_blend(nil, 0, 1)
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
		local gap = (wanted - shown + 180) % 360 - 180

		return math.rad(-math.clamp(gap, -leap.BackTilt, leap.MaxTilt))
	end
end
