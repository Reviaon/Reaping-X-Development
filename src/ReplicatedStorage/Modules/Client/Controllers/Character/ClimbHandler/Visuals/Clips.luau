local Types = require("../Types")

type Node = Types.Node

type Sample = { Name: string, Weight: number }

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Step = Settings.Step

	local function suffix(side: Types.Side): string
		return if side == "Left" then "L" else "R"
	end

	function ClimbHandler:_track(name: string): AnimationTrack?
		local animator = self.Controller.AnimatorService
		if not animator:HasAnimation(name) then return nil end

		return animator:GetTrack(self.Character, name)
	end

	function ClimbHandler:_loop(role: string, node: Node, rate: number?)
		local free = Settings.Clips[role .. "Free"]
		local name = if free and self:_free(node) then free else Settings.Clips[role]
		local speed = rate or 1

		if self.Looping == name and self.LoopTrack and self.LoopTrack.IsPlaying then
			self.LoopTrack:AdjustSpeed(speed)
			return
		end

		local track = self:_track(name)

		if self.LoopTrack and self.LoopTrack ~= track then
			self.LoopTrack:Stop(Settings.Fade)
		end

		self.Looping = name
		self.LoopTrack = track

		if track then
			track.Priority = Settings.Priority
			track.Looped = true
			track:Play(Settings.Fade, 1, speed)
		end
	end

	function ClimbHandler:_stopLoop(fade: number?)
		if self.LoopTrack then
			self.LoopTrack:Stop(fade or Settings.Fade)
		end

		self.Looping = nil
		self.LoopTrack = nil
	end

	--@ A leap's clip plays its landing out under the hang, but not under the next move
	function ClimbHandler:_endShot(fade: number?)
		if self.Shot then
			self.Shot:Stop(fade or Settings.Fade)
			self.Shot = nil
		end
	end

	function ClimbHandler:_shot(name: string, rate: number, fade: number?): AnimationTrack?
		local track = self:_track(name)
		if not track then return nil end

		self:_endShot()

		track.Priority = Settings.Priority
		track.Looped = false
		track:Play(fade or Settings.Fade, 1, rate)
		track.TimePosition = 0

		self:_stopLoop()
		self.Shot = track

		return track
	end

	--@ The two clips either side of a step's angle, weighted by how near each is
	function ClimbHandler:_stepClips(angle: number, lead: Types.Side): { Sample }
		local clips = Step.Clips
		local samples: { Sample } = {}

		for index, clip in clips do
			local before, after = clips[index - 1], clips[index + 1]
			local weight = 1

			if angle < clip.Angle and before then
				weight = math.max(1 - (clip.Angle - angle) / (clip.Angle - before.Angle), 0)
			elseif angle > clip.Angle and after then
				weight = math.max(1 - (angle - clip.Angle) / (after.Angle - clip.Angle), 0)
			end

			if weight > 0.05 then
				table.insert(samples, { Name = Step.Prefix .. clip.Name .. suffix(lead), Weight = weight })
			end
		end

		return samples
	end

	function ClimbHandler:_playStep(step: Types.Step, samples: { Sample })
		local last: Types.Step? = self.Step

		self:_endShot()

		for _, sample in samples do
			local track = self:_track(sample.Name)
			if not track then continue end

			local speed = if track.Length > 0 then track.Length / step.Total else 1

			track.Priority = Settings.Priority
			track.Looped = false
			track:Play(Settings.Fade, sample.Weight, speed)
			track.TimePosition = step.Skip * speed
			step.Tracks[track] = true
		end

		if last then
			for track in last.Tracks do
				if not step.Tracks[track] then
					track:Stop(Settings.Fade)
				end
			end
		end

		self:_stopLoop()
		step.Ends = step.Started + math.max(step.Total - Settings.Fade, 0)
		self.Step = step
	end

	function ClimbHandler:_stepping(): boolean
		local step: Types.Step? = self.Step
		if not step then return false end
		if os.clock() < step.Ends then return true end

		self:_endStep()

		return false
	end

	function ClimbHandler:_endStep(fade: number?)
		local step: Types.Step? = self.Step
		self.Step = nil

		if not step then return end

		for track in step.Tracks do
			track:Stop(fade or Settings.Fade)
		end
	end

	function ClimbHandler:_stopTracks(immediate: boolean?)
		local fade = if immediate then 0 else Settings.Fade

		self:_stopLoop(fade)
		self:_endStep(fade)

		self:_endShot(fade)
	end
end
