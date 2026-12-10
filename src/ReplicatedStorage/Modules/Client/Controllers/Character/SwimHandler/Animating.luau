local Jloader = require("@game/ReplicatedStorage/JLoader")

return function(SwimHandler)
	local AnimatorService = Jloader.GlobalFunctions.AnimatorService
	local GradientBand = Jloader.GlobalFunctions.GradientBand

	local function play(track: AnimationTrack, priority: Enum.AnimationPriority, fade: number, looped: boolean, speed: number?)
		track.Priority = priority
		track.Looped = looped
		track:Play(fade)

		if speed then
			track:AdjustSpeed(speed)
		end
	end

	function SwimHandler:_track(role: string): AnimationTrack?
		local cache = self.Loaded or {}
		self.Loaded = cache

		if cache[role] ~= nil then
			return cache[role] or nil
		end

		local character = self.Character
		local name = self.Settings.Animations[role]
		local animation = name and AnimatorService:GetAnimation(name)

		if not (character and animation) then
			cache[role] = false
			warn(`[SwimHandler] No animation "{tostring(name)}" under Storage.Animations for {role}`)
			return nil
		end

		cache[role] = AnimatorService:LoadAnimation(character, animation) or false

		return cache[role] or nil
	end

	function SwimHandler:_loadTracks()
		local settings = self.Settings

		self.Tracks = {}
		self.Stroke = nil

		for role in settings.Animations do
			self.Tracks[role] = self:_track(role)
		end

		local idle = self.Tracks.Idle

		if idle then
			play(idle, settings.IdlePriority, settings.FadeTime, true)
		end

		local bands = {}
		self.Live = {}

		for role, band in settings.StrokeBands do
			local track = self.Tracks[role]

			if track then
				table.insert(bands, {
					Angle = if type(band) == "table" then band.Angle else band,
					Width = if type(band) == "table" then band.Width else nil,
					Phase = settings.StrokePhases[role],
					Track = track,
				})
				self.Live[role] = track
			end
		end

		self.Band = GradientBand.new(bands, {
			Priority = settings.StrokePriority,
			Fade = settings.FadeTime,
		})
	end

	function SwimHandler:_stopTracks(immediate: boolean?)
		local fade = if immediate then 0 else self.Settings.FadeTime

		if self.Band then
			self.Band:Release(fade)
			self.Band = nil
		end

		for _, track in self.Tracks or {} do
			if track.IsPlaying then
				track:Stop(fade)
			end
		end

		self.Tracks = nil
		self.Stroke = nil
		self.Live = nil
	end

	function SwimHandler:_blend(angle: number?, magnitude: number, rate: number?)
		local band = self.Band
		if not band then return end

		band:Aim(angle or 0, magnitude)
		band:SetRate(rate or 1)
	end

	function SwimHandler:_restroke(mode: string)
		local band, tracks, live = self.Band, self.Tracks, self.Live
		if not (band and tracks and live) then return end

		local wanted = self.Settings.ModeStrokes[mode] or {}

		for role in self.Settings.StrokeBands do
			local playing = wanted[role] or role
			local track = tracks[playing]

			if track and track ~= live[role] then
				band:Swap(live[role], track, self.Settings.StrokePhases[playing] or 0)
				live[role] = track
			end
		end
	end

	function SwimHandler:_dropStroke()
		local tracks = self.Tracks
		local leaving = self.Stroke and self.Stroke ~= "Idle" and tracks and tracks[self.Stroke]

		if leaving and leaving.IsPlaying then
			leaving:Stop(self.Settings.FadeTime)
		end

		self.Stroke = nil
	end

	function SwimHandler:_preShot(role: string, skip: number?): number?
		local settings = self.Settings
		local track = self:_track(role)
		if not track then return nil end

		if track.IsPlaying then
			track:Stop(0)
		end

		play(track, settings.StrokePriority, settings.FadeTime, false)

		if track.Length <= 0 then
			return settings.TransitionFallback
		end

		local into = math.clamp(skip or 0, 0, track.Length)

		if into > 0 then
			track.TimePosition = into
		end

		return track.Length - into
	end

	function SwimHandler:_dropPrelude()
		local prelude = self.Prelude
		if not prelude then return end

		local track = self.Loaded and self.Loaded[prelude.Role]

		if track and track.IsPlaying then
			track:Stop(self.Settings.FadeTime)
		end

		self.Prelude = nil
	end

	function SwimHandler:_oneShot(role: string): number
		local settings = self.Settings
		local track = self.Tracks and self.Tracks[role]

		self:_dropStroke()

		if not track then return 0 end

		if track.IsPlaying then
			track:Stop(0)
		end

		play(track, settings.StrokePriority, settings.FadeTime, false)
		self.Stroke = role

		return track.Length
	end

	function SwimHandler:_animate(wanted: string)
		if not self.Tracks or wanted == self.Stroke then return end

		if wanted == "Idle" then
			self:_dropStroke()
			self.Stroke = "Idle"
		end
	end
end
