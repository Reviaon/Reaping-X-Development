local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("./Config")
local Types = require("./Types")
local Room = require("./Room")

return function(RollHandler)
	local GlobalFunctions = Jloader.GlobalFunctions
	local PhysicsService = GlobalFunctions.PhysicsService

	local function statuses()
		return GlobalFunctions.StatusService
	end

	local function flat(vector: Vector3): Vector3
		return Vector3.new(vector.X, 0, vector.Z)
	end

	local function smoothstep(t: number): number
		return t * t * (3 - 2 * t)
	end

	function RollHandler:_refused(): boolean
		local character = self.Character
		return character == nil or statuses():CheckStatuses(character, Config.Refused)
	end

	function RollHandler:_holdFacing(direction: Vector3)
		local root = self.Root
		local level = flat(direction)
		if not root or level.Magnitude < 1e-3 then return end

		root.CFrame = CFrame.lookAt(root.Position, root.Position + level.Unit)
		root.AssemblyAngularVelocity = Vector3.zero

		if self.Humanoid then
			self.Humanoid.AutoRotate = false
			self.RotateTaken = true
		end
	end

	function RollHandler:_course(fallback: Vector3): Vector3
		local root = self.Root
		local level = if root then flat(root.AssemblyLinearVelocity) else Vector3.zero

		return if level.Magnitude > Config.TurnSpeed then level.Unit else fallback
	end

	function RollHandler:_due(touchdown: Types.Touchdown)
		if touchdown.Due then return end

		touchdown.Due = true

		local character = self.Character
		if character then
			statuses():SetStatus(character, Config.Status, true, Config.Catch.MaxWatch)
		end
	end

	function RollHandler:_roll(touchdown: Types.Touchdown)
		local character, root = self.Character, self.Root
		self.Touchdown = nil

		local track = character and GlobalFunctions.AnimatorService:GetTrack(character, Config.Animation)
		local attachment = root and PhysicsService.ImpulseAttachment(root)

		if not character or not root or not track or not attachment then
			self:_unroll()
			return
		end

		local level = flat(root.AssemblyLinearVelocity)
		local direction = self:_course(touchdown.Heading)
		local entry = math.max(level.Magnitude, Config.MinSpeed)

		if track.IsPlaying then
			track:Stop(0)
		end

		track.Priority = Config.Priority
		track.Looped = false
		track:Play(Config.Fade)
		track.TimePosition = Config.StartAt
		track:AdjustSpeed(Config.Speed)

		local length = if track.Length > 0 then (track.Length - Config.StartAt) / Config.Speed else Config.Fallback
		local duration = math.min(length, Config.MaxTime)

		local velocity = Instance.new("LinearVelocity")
		velocity.Name = PhysicsService.ImpulseName
		velocity:SetAttribute(PhysicsService.ImpulsePriorityAttribute, Config.ImpulsePriority)
		velocity.Attachment0 = attachment
		velocity.RelativeTo = Enum.ActuatorRelativeTo.World
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		velocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		velocity.MaxAxesForce = Vector3.new(1, 0, 1) * root.AssemblyMass * Config.ForcePerMass
		velocity.VectorVelocity = direction * entry
		velocity.Parent = root

		root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)

		local align = Instance.new("AlignOrientation")
		align.Name = Config.AlignName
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

		statuses():SetStatus(character, Config.Status, true, duration)
		statuses():SetStatus(character, Config.RotateStatus, true, duration, Config.FacingSource)

		local service = Jloader.GetService("CombatService")

		if service and service.ReportRoll then
			service.ReportRoll:Fire()
		end
	end

	function RollHandler:_rolling(rolling: Types.Rolling)
		local humanoid = self.Humanoid
		local elapsed = os.clock() - rolling.Began

		if not humanoid or humanoid.Health <= 0 or elapsed >= rolling.Duration or self:_refused() or not rolling.Velocity.Parent then
			self:_unroll()
			return
		end

		local share = smoothstep(math.clamp(elapsed / rolling.Duration, 0, 1))
		local speed = rolling.Entry + (Config.ExitSpeed - rolling.Entry) * share
		local room = Room.Ahead(self.Character, self.Root, rolling.Direction)

		if room < Config.Room.Look then
			speed = math.min(speed, math.max(room - Config.Room.Margin, 0) / Config.Room.Brake)
		end

		rolling.Velocity.VectorVelocity = rolling.Direction * speed
		self:_holdFacing(rolling.Direction)
	end

	function RollHandler:_unroll()
		local rolling: Types.Rolling? = self.Rolling
		local character, humanoid = self.Character, self.Humanoid

		self.Touchdown = nil
		self.Rolling = nil

		if rolling then
			rolling.Velocity:Destroy()
			rolling.Align:Destroy()

			if rolling.Track.IsPlaying then
				rolling.Track:Stop(Config.EndFade)
			end
		end

		if self.RotateTaken and humanoid and humanoid.Parent then
			humanoid.AutoRotate = true
		end

		self.RotateTaken = nil

		if character and character.Parent then
			statuses():RemoveStatus(character, Config.Status)
			statuses():RemoveStatus(character, Config.RotateStatus, Config.FacingSource)
		end
	end
end
