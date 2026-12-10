local Jloader = require("@game/ReplicatedStorage/JLoader")
local Types = require("./Types")

return function(SwimHandler)
	local GlobalFunctions = Jloader.GlobalFunctions
	local PhysicsService = GlobalFunctions.PhysicsService
	local flat = SwimHandler.Flat

	local GROUNDED = {
		[Enum.HumanoidStateType.Landed] = true,
		[Enum.HumanoidStateType.Running] = true,
		[Enum.HumanoidStateType.RunningNoPhysics] = true,
	}

	local function statuses()
		return GlobalFunctions.StatusService
	end

	local function smoothstep(t: number): number
		return t * t * (3 - 2 * t)
	end

	function SwimHandler:_awaitRoll(heading: Vector3)
		local roll = self.Settings.DiveLeap.Roll
		local character = self.Character
		if not character then return end

		self:_unroll()

		self.Touchdown = {
			Began = os.clock(),
			Heading = heading,
		}

		statuses():SetStatus(character, roll.Status, true, self.Settings.DiveLeap.MaxAirtime)
		statuses():SetStatus(character, roll.RotateStatus, true, self.Settings.DiveLeap.MaxAirtime, roll.FacingSource)
	end

	function SwimHandler:_holdFacing(direction: Vector3)
		local root = self.Root
		local level = flat(direction)
		if not root or level.Magnitude < 1e-3 then return end

		root.CFrame = CFrame.lookAt(root.Position, root.Position + level.Unit)
		root.AssemblyAngularVelocity = Vector3.zero

		if self.Humanoid then
			self.Humanoid.AutoRotate = false
		end
	end

	function SwimHandler:_course(fallback: Vector3): Vector3
		local root = self.Root
		local level = if root then flat(root.AssemblyLinearVelocity) else Vector3.zero

		return if level.Magnitude > self.Settings.DiveLeap.Roll.TurnSpeed then level.Unit else fallback
	end

	function SwimHandler:_rollStep()
		local touchdown: Types.Touchdown? = self.Touchdown
		local rolling: Types.Rolling? = self.Rolling

		if rolling then
			self:_rolling(rolling)
			return
		end

		if not touchdown then return end

		local humanoid = self.Humanoid
		local elapsed = os.clock() - touchdown.Began
		local roll = self.Settings.DiveLeap.Roll

		if self.Active or not humanoid or humanoid.Health <= 0 or elapsed > self.Settings.DiveLeap.MaxAirtime or self:_refused() then
			self:_unroll()
			return
		end

		if elapsed >= roll.MinAirtime and GROUNDED[humanoid:GetState()] then
			self:_roll(touchdown)
			return
		end

		touchdown.Heading = self:_course(touchdown.Heading)
		self:_holdFacing(touchdown.Heading)
	end

	function SwimHandler:_roll(touchdown: Types.Touchdown)
		local roll = self.Settings.DiveLeap.Roll
		local character, root = self.Character, self.Root
		self.Touchdown = nil

		local track = self:_track(roll.Role)
		local attachment = root and PhysicsService.ImpulseAttachment(root)

		if not character or not root or not track or not attachment then
			self:_unroll()
			return
		end

		local level = flat(root.AssemblyLinearVelocity)
		local direction = self:_course(touchdown.Heading)
		local entry = math.max(level.Magnitude, roll.MinSpeed)

		if track.IsPlaying then
			track:Stop(0)
		end

		track.Priority = roll.Priority
		track.Looped = false
		track:Play(roll.Fade)
		track.TimePosition = roll.StartAt
		track:AdjustSpeed(roll.Speed)

		local length = if track.Length > 0 then (track.Length - roll.StartAt) / roll.Speed else roll.Fallback
		local duration = math.min(length, roll.MaxTime)

		local velocity = Instance.new("LinearVelocity")
		velocity.Name = PhysicsService.ImpulseName
		velocity:SetAttribute(PhysicsService.ImpulsePriorityAttribute, roll.ImpulsePriority)
		velocity.Attachment0 = attachment
		velocity.RelativeTo = Enum.ActuatorRelativeTo.World
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		velocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		velocity.MaxAxesForce = Vector3.new(1, 0, 1) * root.AssemblyMass * roll.ForcePerMass
		velocity.VectorVelocity = direction * entry
		velocity.Parent = root

		root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)

		local align = Instance.new("AlignOrientation")
		align.Name = roll.AlignName
		align.Mode = Enum.OrientationAlignmentMode.OneAttachment
		align.Attachment0 = attachment
		align.RigidityEnabled = true
		align.CFrame = CFrame.lookAt(Vector3.zero, direction)
		align.Parent = root

		self.Rolling = {
			Track = track,
			Velocity = velocity,
			Align = align,
			Direction = direction,
			Entry = entry,
			Began = os.clock(),
			Duration = duration,
		}

		statuses():SetStatus(character, roll.Status, true, duration)
		statuses():SetStatus(character, roll.RotateStatus, true, duration, roll.FacingSource)
	end

	function SwimHandler:_rolling(rolling: Types.Rolling)
		local roll = self.Settings.DiveLeap.Roll
		local humanoid = self.Humanoid
		local elapsed = os.clock() - rolling.Began

		if self.Active or not humanoid or humanoid.Health <= 0 or elapsed >= rolling.Duration or self:_refused() or not rolling.Velocity.Parent then
			self:_unroll()
			return
		end

		local share = smoothstep(math.clamp(elapsed / rolling.Duration, 0, 1))
		local speed = rolling.Entry + (roll.ExitSpeed - rolling.Entry) * share

		rolling.Velocity.VectorVelocity = rolling.Direction * speed
		self:_holdFacing(rolling.Direction)
	end

	function SwimHandler:_unroll()
		local rolling: Types.Rolling? = self.Rolling
		local character = self.Character

		self.Touchdown = nil
		self.Rolling = nil

		if rolling then
			rolling.Velocity:Destroy()
			rolling.Align:Destroy()

			if rolling.Track.IsPlaying then
				rolling.Track:Stop(self.Settings.DiveLeap.Roll.EndFade)
			end
		end

		if character and character.Parent then
			local roll = self.Settings.DiveLeap.Roll
			statuses():RemoveStatus(character, roll.Status)
			statuses():RemoveStatus(character, roll.RotateStatus, roll.FacingSource)
		end
	end
end
