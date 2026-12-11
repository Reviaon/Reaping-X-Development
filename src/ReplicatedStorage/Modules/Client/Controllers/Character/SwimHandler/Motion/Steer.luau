local UserInputService = game:GetService("UserInputService")

return function(SwimHandler)
	local flat = SwimHandler.Flat
	local levelLook = SwimHandler.LevelLook

	local function share(rate: number, deltaTime: number): number
		return 1 - math.exp(-rate * deltaTime)
	end

	function SwimHandler:_hold(role: string, moving: boolean?)
		local length = self:_oneShot(role)

		if length <= 0 then
			length = self.Settings.TransitionFallback
		end

		self.Held = role
		self.HeldFrom = os.clock()
		self.HeldUntil = self.HeldFrom + length
		self.HeldMoving = moving or nil
	end

	function SwimHandler:_plunge()
		local roles = self.Settings.DiveRoles

		self.Rng = self.Rng or Random.new()
		self.PlungeUntil = os.clock() + self.Settings.DiveTime
		self.Sinking = true
		self:_hold(roles[self.Rng:NextInteger(1, #roles)])
	end

	function SwimHandler:_room(): number?
		local params = self.GroundParams
		local root = self.Root
		if not params or not root then return nil end

		local hit = workspace:Raycast(root.Position, Vector3.new(0, -self.Settings.FloorLook, 0), params)

		return if hit then hit.Distance else nil
	end

	function SwimHandler:_roomAt(point: Vector3): boolean
		local params = self.GroundParams
		if not params then return false end

		local hit = workspace:Raycast(point, Vector3.new(0, -self.Settings.FloorLook, 0), params)

		return hit == nil or hit.Distance >= self.Settings.DiveRoom
	end

	function SwimHandler:CanDive(): boolean
		local room = self:_room()
		return room == nil or room >= self.Settings.DiveRoom
	end

	function SwimHandler:Dive(): boolean
		if not self.Active or self.Mode ~= "Surface" then return false end

		self:_setMode("Diving")
		self:_plunge()

		return true
	end

	function SwimHandler:_keyed(): Vector3
		local keys = self.Settings.MoveKeys
		if UserInputService:GetFocusedTextBox() then return Vector3.zero end

		local x = (if UserInputService:IsKeyDown(keys.Right) then 1 else 0) - (if UserInputService:IsKeyDown(keys.Left) then 1 else 0)
		local z = (if UserInputService:IsKeyDown(keys.Forward) then 1 else 0) - (if UserInputService:IsKeyDown(keys.Backward) then 1 else 0)
		if x == 0 and z == 0 then return Vector3.zero end

		local camera = workspace.CurrentCamera
		local forward = levelLook(camera)
		local right = flat(camera.CFrame.RightVector)
		if not forward or right.Magnitude < 1e-3 then return Vector3.zero end

		local direction = forward * z + right.Unit * x

		return if direction.Magnitude > 0 then direction.Unit else Vector3.zero
	end

	function SwimHandler:_input(): (Vector3, boolean)
		local settings = self.Settings
		local move = self.Humanoid.MoveDirection

		if move.Magnitude <= settings.MoveThreshold then
			move = self:_keyed()
		else
			move = flat(move)
			move = if move.Magnitude > 0 then move.Unit else Vector3.zero
		end

		return move, self.Character:GetAttribute(settings.SprintStatus) ~= nil
	end

	function SwimHandler:_steer(move: Vector3): Vector3
		if move.Magnitude <= self.Settings.MoveThreshold then return Vector3.zero end

		local camera = workspace.CurrentCamera
		local forward = levelLook(camera)
		local right = flat(camera.CFrame.RightVector)
		if not forward or right.Magnitude < 1e-3 then return move end

		local heading = camera.CFrame.LookVector * move:Dot(forward) + camera.CFrame.RightVector * move:Dot(right.Unit)

		return if heading.Magnitude > 0 then heading.Unit else Vector3.zero
	end

	function SwimHandler:_blocked(heading: Vector3): boolean
		local settings = self.Settings
		local params = self.GroundParams
		local root = self.Root
		if not params or not root or heading.Magnitude <= 0 then return false end

		local hit = workspace:Blockcast(root.CFrame, root.Size * settings.ObstacleShape, heading.Unit * settings.ObstacleReach, params)

		return hit ~= nil and hit.Normal.Y < settings.WallNormal
	end

	function SwimHandler:_sink(closed: Vector3, depth: number, plunging: boolean, steering: boolean): Vector3
		local entry = self.Settings.Entry
		local left = entry.Depth - depth
		local most = math.sqrt(2 * entry.Brake * math.max(left, 0))

		if closed.Y < -most then
			closed = Vector3.new(closed.X, -most, closed.Z)
		end

		if steering or (not plunging and left <= entry.Settle and closed.Y > -entry.Rest) then
			self.Sinking = nil
		end

		return closed
	end

	function SwimHandler:_descentAllowed(): number?
		local settings = self.Settings
		local room = self:_room()
		if not room then return nil end

		return math.sqrt(2 * settings.FloorBrake * math.max(room - settings.FloorClearance, 0))
	end

	function SwimHandler:_update(deltaTime: number, surface: number, depth: number)
		local settings = self.Settings
		local root, velocity, float = self.Root, self.Velocity, self.Float
		if not velocity or not float then return end

		local move, sprint = self:_input()

		local dive = self.DiveRequested == true
		self.DiveRequested = false

		local boost = self.BoostRequested == true
		self.BoostRequested = false

		local leap = self.LeapRequested == true
		self.LeapRequested = false

		if self.Dolphin then
			self:_dolphinStep(deltaTime, depth, sprint, move)
			return
		end

		local now = os.clock()
		local plunging = self.PlungeUntil ~= nil and now < self.PlungeUntil

		if not plunging then
			self.PlungeUntil = nil
		end

		local held = self.HeldUntil ~= nil and now < self.HeldUntil
		local breakAfter = self.Held and settings.HoldBreak[self.Held]

		if held and breakAfter and self.HeldFrom and now - self.HeldFrom >= breakAfter and move.Magnitude > settings.MoveThreshold then
			self.HeldUntil = now
			held = false
		end

		local frozen = held and not self.HeldMoving

		if not held then
			self.Held = nil
			self.HeldUntil = nil
			self.HeldMoving = nil
		elseif frozen then
			move = Vector3.zero
		end

		local heading = if self.Mode == "Diving" then self:_steer(move) else move
		local leapMove = move

		if heading.Magnitude > settings.MoveThreshold and self:_blocked(heading) then
			heading = Vector3.zero
			move = Vector3.zero
		end

		local sinking = heading.Y < -settings.SinkLook

		if self.Mode == "Diving" and not frozen and depth < settings.HeadHeight and not sinking then
			self:_setMode("Surface")
			self:_hold("Resurface")
			held = true
			frozen = true
			move = Vector3.zero
			heading = move
		end

		if self.Mode == "Surface" and leap and not frozen and self:Leap(leapMove, sprint) then
			return
		end

		if self.Mode == "Surface" and dive and not frozen and self:CanDive() then
			self:Dive()
			plunging = true
			held = true
			frozen = true
			move = Vector3.zero
			heading = move
		end

		if self.Mode == "Diving" and boost and not held and now >= (self.BoostReady or 0)
			and heading.Magnitude > settings.MoveThreshold
		then
			local camera = workspace.CurrentCamera

			if camera and heading:Dot(camera.CFrame.LookVector) >= settings.BoostAhead then
				self:_hold("Boost", true)
				held = true
				self.BoostFrom = now + settings.BoostFrame
				self.BoostReady = self.HeldUntil + settings.BoostCooldown
			end
		end

		local boosting = held and self.Held == "Boost" and now >= (self.BoostFrom or math.huge)

		self:_lens(boosting, deltaTime)

		local pace, target
		local moving = heading.Magnitude > settings.MoveThreshold

		if self.Mode == "Surface" then
			pace = if sprint then settings.SurfaceSprint else settings.SurfaceSpeed
			target = move * pace
			local ahead = math.clamp(velocity.VectorVelocity:Dot(root.CFrame.LookVector) / settings.SurfaceSpeed, 0, 1)
			local aim = settings.FloatDepth + (settings.FloatStroke - settings.FloatDepth) * ahead

			float.Position = Vector3.new(root.Position.X, surface - aim, root.Position.Z)

			self:_effect(moving)
			self:_placeEffect(surface)
		else
			pace = if sprint then settings.DivingSprint else settings.DivingSpeed

			if boosting then
				pace *= settings.BoostSpeed
			end

			target = if plunging then heading * pace + Vector3.new(0, -settings.DiveSpeed, 0) else heading * pace
		end

		local asked = target.Magnitude > settings.MoveThreshold
		local closed = velocity.VectorVelocity:Lerp(target, share(if asked then settings.Acceleration else settings.Drag, deltaTime))

		if self.Mode == "Diving" then
			local allowed = self:_descentAllowed()

			if allowed and closed.Y < -allowed then
				closed = Vector3.new(closed.X, -allowed, closed.Z)
			end

			if self.Sinking then
				closed = self:_sink(closed, depth, plunging, moving and not frozen)
			end
		end

		velocity.VectorVelocity = closed

		self:_face(self.Mode == "Diving" and not frozen)

		self.LeanWanted = not frozen
		self.LeanHeading = if boosting then heading else nil

		local cruise = if self.Mode == "Surface" then settings.SurfaceSpeed else settings.DivingSpeed
		local rate = math.clamp(closed.Magnitude / cruise, settings.StrokeRateMin, settings.StrokeRateMax)

		if held then
			self:_animate(self.Held)
			self:_blend(nil, 0, rate)
			self:_tread(surface, false)
		else
			self:_animate("Idle")
			self:_tread(surface, not moving)

			local angle, magnitude = 0, 0

			if moving then
				angle = math.deg(math.atan2(heading:Dot(root.CFrame.RightVector), heading:Dot(root.CFrame.LookVector)))
				magnitude = math.clamp(closed.Magnitude / pace, 0, 1)
			end

			self:_blend(angle, magnitude, rate)
		end
	end
end
