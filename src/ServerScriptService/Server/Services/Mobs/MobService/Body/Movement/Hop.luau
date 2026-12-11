local Attacks = require("../../Combat/Attacks")

local Hop = {}

local REANIMATE = 0.5

function Hop.Clip(mob, dash, direction: Vector3): string?
	if direction.Magnitude < 1e-3 then return nil end

	local relative = mob.Root.CFrame:VectorToObjectSpace(direction.Unit)
	local forward, side = -relative.Z, relative.X
	local animations = dash.animations or {}

	if forward >= math.abs(side) then return nil end
	if -forward >= math.abs(side) then return animations.Back end

	return if side > 0 then animations.Right else animations.Left
end

function Hop.Animate(mob, dash, data, direction: Vector3, now: number)
	local animation = Hop.Clip(mob, dash, direction)

	if animation and (animation ~= data.Animation or now - (data.AnimatedAt or 0) >= REANIMATE) then
		data.Animation = animation
		data.AnimatedAt = now
		mob.Animation:PlayAction(mob.Animation:Variant(animation), dash.playback)
		Attacks.Shot(mob, dash.visual, dash.playback)
	end
end

return Hop
