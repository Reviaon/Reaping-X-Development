local Types = require("./Types")

return function(SwimHandler)
	function SwimHandler:_heading(horizon: number): Types.Landing?
		local root = self.Root
		if not root then return nil end

		return self:_arc(root.Position, root.AssemblyLinearVelocity, horizon)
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
		if (landing.Sinking or 0) < settings.PlungeSpeed then return end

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
		self.HeldUntil = prelude.Until
		self.HeldMoving = nil
		self.PlungeUntil = os.clock() + self.Settings.DiveTime
		self.Sinking = true
	end
end
