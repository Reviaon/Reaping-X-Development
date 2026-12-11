local Types = require("../Types")

return function(SwimHandler)
	function SwimHandler:_plungeSpeed(): number
		local settings = self.Settings
		local character = self.Character
		local running = character ~= nil and character:GetAttribute(settings.RunStatus) ~= nil

		return if running then settings.RunPlungeSpeed else settings.PlungeSpeed
	end

	function SwimHandler:_gravity(): number
		local root = self.Root
		local gravity = workspace.Gravity
		if not root then return gravity end

		local lift = 0

		for _, child in root:GetChildren() do
			if child:IsA("VectorForce") and child.Enabled and child.RelativeTo == Enum.ActuatorRelativeTo.World then
				lift += child.Force.Y
			end
		end

		return math.max(gravity - lift / math.max(root.AssemblyMass, 1e-3), 1)
	end

	function SwimHandler:_heading(horizon: number): Types.Landing?
		local root = self.Root
		if not root then return nil end

		return self:_arc(root.Position, root.AssemblyLinearVelocity, horizon, self:_gravity())
	end

	function SwimHandler:_preDive()
		local settings = self.Settings
		local root, humanoid = self.Root, self.Humanoid
		if not root then return end

		local grounded = humanoid and humanoid.FloorMaterial ~= Enum.Material.Air
		local now = os.clock()
		local rising = root.AssemblyLinearVelocity.Y
		local prelude: Types.Prelude? = self.Prelude

		if prelude then
			if grounded or rising >= 0 or now > prelude.Until + settings.DiveGrace then
				self:_dropPrelude()
				return
			end

			local landing = self:_heading(settings.DiveLead + settings.DiveGrace)

			if landing and landing.Kind ~= "Water" then
				self:_dropPrelude()
			end
			return
		end

		if rising >= 0 or grounded then return end

		local landing = self:_heading(settings.DiveLead)
		if not landing or landing.Kind ~= "Water" then return end
		if (landing.Sinking or 0) < self:_plungeSpeed() then return end

		local roles = settings.DiveRoles
		self.Rng = self.Rng or Random.new()

		local role = roles[self.Rng:NextInteger(1, #roles)]
		local length = self:_preShot(role, settings.DiveLead - landing.Time)

		if length then
			self.Prelude = { Role = role, Until = now + length }
		end
	end

	function SwimHandler:_adopt(prelude: Types.Prelude)
		self.Stroke = prelude.Role
		self.Held = prelude.Role
		self.HeldFrom = os.clock()
		self.HeldUntil = prelude.Until
		self.HeldMoving = nil
		self.PlungeUntil = os.clock() + self.Settings.DiveTime
		self.Sinking = true
	end
end
