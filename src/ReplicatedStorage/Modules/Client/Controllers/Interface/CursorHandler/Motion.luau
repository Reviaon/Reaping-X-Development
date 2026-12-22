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

return Motion
