export type BandSpec = {
	Angle: number,
	Track: AnimationTrack,
	Width: number?,
	Phase: number?,
}

export type Options = {
	Width: number?,
	Priority: Enum.AnimationPriority?,
	Fade: number?,
	Floor: number?,
	Silent: number?,
}

type Band = {
	Angle: number,
	Track: AnimationTrack,
	Width: number,
	Phase: number,
	Weight: number,
	Raw: number,
	Owed: number?,
}

local GradientBand = {}
GradientBand.__index = GradientBand

export type GradientBand = typeof(setmetatable({} :: {
	Bands: { Band },
	Priority: Enum.AnimationPriority?,
	Fade: number,
	Floor: number,
	Silent: number,
	Rate: number,
}, GradientBand))

local function around(a: number, b: number): number
	local d = (a - b) % 360
	return if d > 180 then 360 - d else d
end

function GradientBand.new(bands: { BandSpec }, options: Options?): GradientBand
	local settings = options or {}

	local self = setmetatable({
		Bands = {},
		Priority = settings.Priority,
		Fade = settings.Fade or 0.2,
		Floor = settings.Floor or 0.02,
		Silent = settings.Silent or 0.001,
		Rate = 1,
	}, GradientBand)

	for _, spec in bands do
		table.insert(self.Bands, {
			Angle = spec.Angle % 360,
			Track = spec.Track,
			Width = spec.Width or settings.Width or -1,
			Phase = spec.Phase or 0,
			Weight = 0,
			Raw = 0,
		})
	end

	for _, band in self.Bands do
		if band.Width < 0 then
			local nearest = 180

			for _, other in self.Bands do
				if other ~= band then
					nearest = math.min(nearest, around(band.Angle, other.Angle))
				end
			end

			band.Width = nearest
		end
	end

	return self
end

function GradientBand.Aim(self: GradientBand, angle: number?, magnitude: number?)
	local amount = math.clamp(magnitude or 0, 0, 1)
	local total = 0

	for _, band in self.Bands do
		local distance = around(angle or 0, band.Angle)
		local raw = 0

		if band.Width > 0 and distance < band.Width then
			raw = 0.5 + 0.5 * math.cos(math.pi * distance / band.Width)
		end

		band.Raw = raw
		total += raw
	end

	for _, band in self.Bands do
		self:_set(band, if total > 0 then band.Raw / total * amount else 0)
	end
end

function GradientBand._phase(self: GradientBand): number?
	local heaviest, best = nil, -1

	for _, band in self.Bands do
		local track = band.Track

		if track.IsPlaying and track.Length > 0 and band.Weight > best then
			heaviest, best = band, band.Weight
		end
	end

	if not heaviest then return nil end

	local track = heaviest.Track

	return (track.TimePosition / track.Length - heaviest.Phase) % 1
end

function GradientBand._seed(_self: GradientBand, band: Band)
	local track = band.Track
	if not band.Owed or track.Length <= 0 then return end

	track.TimePosition = ((band.Owed + band.Phase) % 1) * track.Length
	band.Owed = nil
end

function GradientBand._set(self: GradientBand, band: Band, weight: number)
	local track = band.Track

	if weight < self.Floor then
		if track.IsPlaying then
			track:AdjustWeight(self.Silent, self.Fade)
		end

		band.Weight = 0
		return
	end

	if not track.IsPlaying then
		local phase = self:_phase()

		if self.Priority then
			track.Priority = self.Priority
		end

		track.Looped = true
		track:Play(self.Fade, weight, self.Rate)

		band.Owed = phase
		self:_seed(band)
	else
		self:_seed(band)
		track:AdjustWeight(weight, self.Fade)
	end

	band.Weight = weight
end

function GradientBand.Swap(self: GradientBand, old: AnimationTrack?, new: AnimationTrack?, offset: number?): boolean
	if not (old and new) or old == new then return false end

	for _, band in self.Bands do
		if band.Track == old then
			local weight = band.Weight
			local phase = self:_phase()

			if old.IsPlaying then
				old:Stop(self.Fade)
			end

			band.Track = new
			band.Weight = 0
			band.Phase = offset or band.Phase

			if weight > 0 then
				self:_set(band, weight)
				band.Owed = phase or band.Owed
				self:_seed(band)
			end

			return true
		end
	end

	return false
end

function GradientBand.SetRate(self: GradientBand, rate: number?)
	self.Rate = rate or 1

	for _, band in self.Bands do
		if band.Track.IsPlaying then
			band.Track:AdjustSpeed(self.Rate)
		end
	end
end

function GradientBand.Release(self: GradientBand, fade: number?)
	for _, band in self.Bands do
		if band.Track.IsPlaying then
			band.Track:Stop(fade or self.Fade)
		end

		band.Weight = 0
		band.Owed = nil
	end
end

return GradientBand
