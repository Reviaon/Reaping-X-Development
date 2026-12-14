local Ripples = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Ripples")

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function crossed(from: number, to: number, at: number): boolean
	if to >= from then
		return from < at and to >= at
	end

	return from < at or to >= at
end

local function levelOf(root: BasePart): CFrame?
	local look = flat(root.CFrame.LookVector)
	if look.Magnitude < 1e-3 then return nil end

	local at = flat(root.Position)

	return CFrame.lookAt(at, at + look.Unit)
end

return function(SwimHandler)
	function SwimHandler:_tread(surface: number, idle: boolean)
		local settings = self.Settings.Tread
		local track = self.Tracks and self.Tracks.Idle
		local root, character = self.Root, self.Character

		if not idle or self.Mode ~= "Surface" or not track or not track.IsPlaying or track.WeightCurrent < settings.MinWeight or not root or not character then
			self.TreadAt = nil
			self.TreadTips = nil
			return
		end

		local level = levelOf(root)
		if not level then return end

		local now = track.TimePosition
		local last = self.TreadAt
		local due = last ~= nil and crossed(last, now, settings.At)
		local before = self.TreadTips
		local tips = {}

		self.TreadAt = now
		self.TreadTips = tips

		for _, hand in settings.Hands do
			local arm = character:FindFirstChild(hand.Arm)
			if not arm or not arm:IsA("BasePart") then continue end

			local tip = (arm.CFrame * CFrame.new(0, -arm.Size.Y / 2, 0)).Position
			local here = level:PointToObjectSpace(tip)
			tips[hand.Arm] = here

			if not due then continue end

			local previous = before and before[hand.Arm]
			local sweep = if previous then flat(level:VectorToWorldSpace(here - previous)) else Vector3.zero
			local out = if sweep.Magnitude > settings.MinSweep then sweep.Unit else flat(level.RightVector) * hand.Side

			Ripples.Emit(settings.Kind, Vector3.new(tip.X, surface, tip.Z), out, {
				Anchor = root,
				Attach = true,
				Scale = settings.Scale,
				Duration = settings.Duration,
				Transparency = settings.Transparency,
				Drift = out * settings.Drift,
			})
		end
	end
end
