return function(SwimHandler)
	local levelLook = SwimHandler.LevelLook

	local function share(rate: number, deltaTime: number): number
		return 1 - math.exp(-rate * deltaTime)
	end

	local function spring(position: number, velocity: number, target: number, frequency: number, deltaTime: number): (number, number)
		local omega = frequency * 2 * math.pi
		local decay = math.exp(-omega * deltaTime)
		local offset = position - target
		local push = (velocity + omega * offset) * deltaTime

		return target + (offset + push) * decay, (velocity - omega * push) * decay
	end

	local function smoothstep(t: number): number
		return t * t * (3 - 2 * t)
	end

	local function same(a: CFrame, b: CFrame): boolean
		return (a.Position - b.Position).Magnitude < 1e-3
			and (a.LookVector - b.LookVector).Magnitude < 1e-3
			and (a.UpVector - b.UpVector).Magnitude < 1e-3
	end

	function SwimHandler:_findRootJoint(): Motor6D?
		local root = self.Root
		local joint = root and root:FindFirstChild("RootJoint")

		return if joint and joint:IsA("Motor6D") then joint else nil
	end

	function SwimHandler:_joint(): Motor6D?
		local joint = self.RootJoint
		if joint and joint.Parent then return joint end

		local now = os.clock()
		if self.JointLooked and now - self.JointLooked < 1 then return nil end

		self.JointLooked = now
		self.RootJoint = self:_findRootJoint()
		self.BaseC0 = nil
		self.WrittenC0 = nil

		return self.RootJoint
	end

	function SwimHandler:_forgetTurn()
		self.LeanTurn = nil
		self.LastHeading = nil
		self.TurnSamples = nil
		self.TurnUnwrapped = nil
	end

	function SwimHandler:_turnRate(deltaTime: number): number
		local camera = workspace.CurrentCamera
		local look = camera and levelLook(camera)

		if not look or deltaTime <= 0 then
			self.LastHeading = nil
			self.TurnSamples = nil
			return 0
		end

		local heading = math.atan2(-look.X, -look.Z)
		local last = self.LastHeading
		local now = os.clock()

		self.LastHeading = heading

		local unwrapped = self.TurnUnwrapped or 0

		if last then
			unwrapped += (heading - last + math.pi) % (2 * math.pi) - math.pi
		end

		self.TurnUnwrapped = unwrapped

		local samples = self.TurnSamples or {}
		self.TurnSamples = samples

		table.insert(samples, { now, unwrapped })

		while #samples > 2 and now - samples[2][1] >= self.Settings.TurnWindow do
			table.remove(samples, 1)
		end

		local oldest = samples[1]
		local span = now - oldest[1]
		if span <= 1e-3 then return 0 end

		return (unwrapped - oldest[2]) / span
	end

	function SwimHandler:_lean(deltaTime: number, enabled: boolean, boostHeading: Vector3?)
		local settings = self.Settings
		if not enabled and self.LeanPitch == nil then return end

		local root = self.Root
		if not self:_joint() or not root then return end

		local fade = self.LeanFade or 0

		if enabled then
			fade = math.min(fade + deltaTime / settings.LeanEngageTime, 1)
		else
			fade = math.max(fade - deltaTime / settings.LeanReleaseTime, 0)
		end

		self.LeanFade = fade
		self.LeanReleasing = not enabled

		if not enabled then
			self.LeanRollVelocity = 0
			self.LeanPitchVelocity = 0
			self.LeanYawVelocity = 0
			self:_forgetTurn()

			if fade <= 0 then
				self:_dropLean()
			end

			return
		end

		local boosting = boostHeading ~= nil and boostHeading.Magnitude > settings.MoveThreshold
		local pitchTarget, yawTarget, rollTarget = 0, 0, 0
		local camera = workspace.CurrentCamera

		if camera then
			local aim = if boosting and boostHeading then boostHeading.Unit else camera.CFrame.LookVector
			local look = root.CFrame:VectorToObjectSpace(aim)
			local pitchMax = math.rad(if boosting then settings.BoostPitchMax else settings.LeanPitchMax)
			local yawMax = math.rad(if boosting then settings.BoostYawMax else settings.LeanYawMax)
			local rollMax = math.rad(if boosting then settings.BoostRollMax else settings.LeanRollMax)
			local bank = if boosting then settings.BoostBankPerRadian else settings.LeanBankPerRadian

			local pitchDown = if self.Mode == "Surface" then math.rad(math.min(settings.SurfacePitchDown, settings.LeanPitchMax)) else pitchMax

			pitchTarget = math.clamp(math.asin(math.clamp(look.Y, -1, 1)), -pitchDown, pitchMax)
			yawTarget = math.clamp(math.atan2(-look.X, -look.Z), -yawMax, yawMax)

			local turn = self.LeanTurn or 0
			turn += (self:_turnRate(deltaTime) - turn) * share(settings.TurnSmoothing, deltaTime)
			self.LeanTurn = turn

			rollTarget = math.clamp(turn * math.rad(bank), -rollMax, rollMax)
		else
			self:_forgetTurn()
		end

		local frequency = if boosting then settings.BoostLeanFrequency else settings.LeanFrequency

		self.LeanPitch, self.LeanPitchVelocity = spring(self.LeanPitch or 0, self.LeanPitchVelocity or 0, pitchTarget, frequency, deltaTime)
		self.LeanYaw, self.LeanYawVelocity = spring(self.LeanYaw or 0, self.LeanYawVelocity or 0, yawTarget, frequency, deltaTime)
		self.LeanRoll, self.LeanRollVelocity = spring(self.LeanRoll or 0, self.LeanRollVelocity or 0, rollTarget, settings.RollFrequency, deltaTime)
	end

	function SwimHandler:_flightLean(deltaTime: number): boolean
		local tilt = self:_flightTilt()
		if not tilt then return false end

		local frequency = self.Settings.DiveLeap.TiltFrequency

		self.LeanFade = 1
		self.LeanReleasing = false
		self.LeanPitch, self.LeanPitchVelocity = spring(self.LeanPitch or 0, self.LeanPitchVelocity or 0, tilt, frequency, deltaTime)
		self.LeanYaw, self.LeanYawVelocity = spring(self.LeanYaw or 0, self.LeanYawVelocity or 0, 0, frequency, deltaTime)
		self.LeanRoll, self.LeanRollVelocity = spring(self.LeanRoll or 0, self.LeanRollVelocity or 0, 0, frequency, deltaTime)
		self:_forgetTurn()

		return true
	end

	function SwimHandler:_stepLean(deltaTime: number)
		self:_flight()
		self:_rollStep()

		if not (self.Flight and self:_flightLean(deltaTime)) then
			self:_lean(deltaTime, self.Active == true and self.LeanWanted == true, self.LeanHeading)
		end

		self:_writeLean()
	end

	function SwimHandler:_writeLean()
		local joint = self.RootJoint
		if self.LeanPitch == nil or not joint or not joint.Parent then return end

		local settings = self.Settings
		local character = self.Character

		if character and character:GetAttribute(settings.JointOwnerAttribute) == nil then
			character:SetAttribute(settings.JointOwnerAttribute, "Swim")
		end

		local current = joint.C0

		if not self.BaseC0 or not self.WrittenC0 or not same(current, self.WrittenC0) then
			self.BaseC0 = current
		end

		local base = self.BaseC0
		local weight = smoothstep(self.LeanFade or 0)
		local roll = self.LeanRoll * weight * settings.LeanRollSign

		local inner = CFrame.Angles(0, self.LeanYaw * weight, 0)
			* CFrame.Angles(self.LeanPitch * weight, 0, 0)
			* base.Rotation

		local axis = self.LeanReleasing and self.LeanAxis

		if not axis then
			local posed = inner * joint.Transform.Rotation * joint.C1.Rotation:Inverse()

			axis = if settings.LeanRollAxis == "Look" then posed.LookVector else posed.UpVector
			self.LeanAxis = axis
		end

		local leaned = CFrame.new(base.Position) * CFrame.fromAxisAngle(axis, roll) * inner

		joint.C0 = leaned
		self.WrittenC0 = leaned
	end

	function SwimHandler:_dropLean()
		local joint = self.RootJoint

		if joint and joint.Parent and self.BaseC0 and self.WrittenC0 and same(joint.C0, self.WrittenC0) then
			joint.C0 = self.BaseC0
		end

		self.LeanPitch = nil
		self.LeanYaw = nil
		self.LeanRoll = nil
		self:_forgetTurn()
		self.LeanRollVelocity = nil
		self.LeanPitchVelocity = nil
		self.LeanYawVelocity = nil
		self.LeanFade = nil
		self.LeanReleasing = nil
		self.LeanAxis = nil
		self.BaseC0 = nil
		self.WrittenC0 = nil

		local character = self.Character
		local owner = self.Settings.JointOwnerAttribute

		if character and character:GetAttribute(owner) == "Swim" then
			character:SetAttribute(owner, nil)
		end
	end
end
