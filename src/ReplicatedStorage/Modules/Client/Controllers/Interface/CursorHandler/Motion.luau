local Types = require("./Types")

local Motion = {}

function Motion.Lerp(from: number, to: number, share: number): number
	return from + (to - from) * share
end

function Motion.Ease(from: number, to: number, rate: number, dt: number): number
	return to + (from - to) * math.exp(-rate * dt)
end

function Motion.Out(share: number): number
	return 1 - (1 - math.clamp(share, 0, 1)) ^ 3
end

function Motion.Smooth(share: number): number
	local held = math.clamp(share, 0, 1)
	return held * held * (3 - 2 * held)
end

function Motion.Span(share: number, span: Types.Span): number
	return math.clamp((share - span.From) / span.Lasts, 0, 1)
end

function Motion.Between(from: Types.Pose, to: Types.Pose, share: number): Types.Pose
	return {
		Radius = Motion.Lerp(from.Radius, to.Radius, share),
		Open = Motion.Lerp(from.Open, to.Open, share),
		Opacity = Motion.Lerp(from.Opacity, to.Opacity, share),
		Gap = Motion.Lerp(from.Gap or 0, to.Gap or 0, share),
	}
end

function Motion.Follow(from: Types.Pose, to: Types.Pose, rate: number, dt: number): Types.Pose
	return Motion.Between(to, from, math.exp(-rate * dt))
end

return Motion
