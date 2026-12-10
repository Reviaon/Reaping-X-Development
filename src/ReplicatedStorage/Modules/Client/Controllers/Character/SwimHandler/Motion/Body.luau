return function(SwimHandler)
	local function flat(vector: Vector3): Vector3
		return Vector3.new(vector.X, 0, vector.Z)
	end

	local function levelLook(camera: Camera): Vector3?
		local look = flat(camera.CFrame.LookVector)

		if look.Magnitude < 1e-3 then
			look = flat(camera.CFrame.UpVector)
		end

		return if look.Magnitude >= 1e-3 then look.Unit else nil
	end

	SwimHandler.Flat = flat
	SwimHandler.LevelLook = levelLook

	function SwimHandler:_build(arriving: Vector3)
		local settings = self.Settings
		local root = self.Root
		local trove = self.Swim
		local mass = root.AssemblyMass

		local attachment = trove:Add(Instance.new("Attachment"))
		attachment.Name = "SwimAttachment"
		attachment.Parent = root

		local velocity = trove:Add(Instance.new("LinearVelocity"))
		velocity.Name = "SwimVelocity"
		velocity.Attachment0 = attachment
		velocity.RelativeTo = Enum.ActuatorRelativeTo.World
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		velocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		velocity.MaxAxesForce = Vector3.zero
		velocity.VectorVelocity = arriving
		velocity.Parent = root

		local facing = trove:Add(Instance.new("AlignOrientation"))
		facing.Name = "SwimFacing"
		facing.Mode = Enum.OrientationAlignmentMode.OneAttachment
		facing.Attachment0 = attachment
		facing.RigidityEnabled = false
		facing.MaxTorque = settings.TurnTorque * mass
		facing.Responsiveness = settings.TurnResponsiveness
		facing.CFrame = CFrame.lookAt(Vector3.zero, flat(root.CFrame.LookVector).Unit)
		facing.Parent = root

		local float = trove:Add(Instance.new("AlignPosition"))
		float.Name = "SwimFloat"
		float.Mode = Enum.PositionAlignmentMode.OneAttachment
		float.Attachment0 = attachment
		float.RigidityEnabled = false
		float.ApplyAtCenterOfMass = true
		float.ForceRelativeTo = Enum.ActuatorRelativeTo.World
		float.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		float.MaxAxesForce = Vector3.new(0, settings.FloatForce, 0)
		float.MaxVelocity = settings.FloatVelocity
		float.Responsiveness = settings.FloatResponsiveness
		float.Position = root.Position
		float.Enabled = false
		float.Parent = root

		self.Mass = mass
		self.Velocity = velocity
		self.Facing = facing
		self.Float = float
	end

	function SwimHandler:_applyMode(mode: string)
		local velocity, float, root = self.Velocity, self.Float, self.Root
		if not velocity or not float then return end

		local force = self.Settings.MoveForce * self.Mass

		if mode == "Surface" then
			velocity.MaxAxesForce = Vector3.new(force, 0, force)
			float.Position = root.Position
			float.Enabled = true
		else
			velocity.VectorVelocity = root.AssemblyLinearVelocity
			velocity.MaxAxesForce = Vector3.new(force, force, force)
			float.Enabled = false
		end
	end

	function SwimHandler:_face(pitched: boolean)
		local facing = self.Facing
		local camera = workspace.CurrentCamera
		if not facing or not camera then return end

		local look = if pitched then camera.CFrame.LookVector else levelLook(camera)
		if not look or look.Magnitude < 1e-3 then return end

		local up = if math.abs(look.Unit.Y) > 0.99 then camera.CFrame.UpVector else Vector3.yAxis

		facing.CFrame = CFrame.lookAt(Vector3.zero, look.Unit, up)
	end
end
