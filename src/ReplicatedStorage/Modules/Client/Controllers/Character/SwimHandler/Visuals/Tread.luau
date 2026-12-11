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

return function(SwimHandler)
	function SwimHandler:_tread(surface: number, idle: boolean)
		local settings = self.Settings.Tread
		local track = self.Tracks and self.Tracks.Idle
		local root, character = self.Root, self.Character

		if not idle or self.Mode ~= "Surface" or not track or not track.IsPlaying or track.WeightCurrent < settings.MinWeight or not root or not character then
			self.TreadAt = nil
			return
		end

		local now = track.TimePosition
		local last = self.TreadAt
		self.TreadAt = now

		if not last or not crossed(last, now, settings.At) then return end

		local right = flat(root.CFrame.RightVector)
		if right.Magnitude < 1e-3 then return end

		right = right.Unit

		for _, hand in settings.Hands do
			local arm = character:FindFirstChild(hand.Arm)
			if not arm or not arm:IsA("BasePart") then continue end

			local tip = (arm.CFrame * CFrame.new(0, -arm.Size.Y / 2, 0)).Position
			local out = right * hand.Side

			Ripples.Emit(settings.Kind, Vector3.new(tip.X, surface, tip.Z), out, {
				Scale = settings.Scale,
				Duration = settings.Duration,
				Transparency = settings.Transparency,
				Drift = out * settings.Drift,
			})
		end
	end
end
