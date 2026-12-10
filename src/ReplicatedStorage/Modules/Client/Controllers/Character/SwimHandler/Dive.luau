local Jloader = require("@game/ReplicatedStorage/JLoader")
local Types = require("./Types")

return function(SwimHandler)
	local Water = Jloader.GlobalFunctions.Water

	function SwimHandler:_falling(): (number?, number?, number?)
		local settings = self.Settings
		local root = self.Root
		local gravity = workspace.Gravity
		if not root or gravity <= 0 then return nil end

		local surface, _, depth = Water.At(root.Position, settings.DiveLook)
		if not depth or depth >= 0 then return nil end

		local params = self:_ensureParams()

		if params and workspace:Raycast(root.Position, Vector3.new(0, depth, 0), params) then
			return nil
		end

		local rising = root.AssemblyLinearVelocity.Y
		local speed = math.sqrt(rising * rising + 2 * gravity * -depth)

		return (rising + speed) / gravity, speed, surface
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
			if rising >= 0 or now > prelude.Until + settings.DiveGrace then
				self:_dropPrelude()
			end
			return
		end

		if rising >= 0 or grounded then return end

		local time, speed, surface = self:_falling()
		if not time or time > settings.DiveLead or not speed or not surface then return end
		if speed < settings.PlungeSpeed then return end

		self:_ensureParams()

		if not self:_roomAt(Vector3.new(root.Position.X, surface, root.Position.Z)) then return end

		local roles = settings.DiveRoles
		self.Rng = self.Rng or Random.new()

		local role = roles[self.Rng:NextInteger(1, #roles)]
		local length = self:_preShot(role, settings.DiveLead - time)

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
	end
end
