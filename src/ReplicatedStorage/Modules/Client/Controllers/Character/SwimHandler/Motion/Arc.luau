local Jloader = require("@game/ReplicatedStorage/JLoader")
local Types = require("../Types")

return function(SwimHandler)
	local Water = Jloader.GlobalFunctions.Water

	local function solid(hit: RaycastResult?): boolean
		return hit ~= nil and not Water.Is(hit.Instance)
	end

	function SwimHandler:_sweep(from: Vector3, to: Vector3, params: RaycastParams): number?
		local arc = self.Settings.Arc
		local drop = Vector3.new(0, -arc.FeetDrop, 0)
		local span = to - from
		if span.Magnitude < 1e-4 then return nil end

		local best: number? = nil

		for _, offset in { Vector3.zero, drop } do
			local hit = workspace:Raycast(from + offset, span, params)

			if solid(hit) then
				local share = (hit :: RaycastResult).Distance / span.Magnitude

				if not best or share < best then
					best = share
				end
			end
		end

		return best
	end

	function SwimHandler:_arc(origin: Vector3, launch: Vector3, horizon: number, pull: number?): Types.Landing?
		local arc = self.Settings.Arc
		local params = self:_ensureParams()
		if not params or horizon <= 0 then return nil end

		local gravity = pull or workspace.Gravity

		local function at(time: number): Vector3
			return origin + launch * time - Vector3.yAxis * (0.5 * gravity * time * time)
		end

		local function falling(time: number): number
			return gravity * time - launch.Y
		end

		local startSurface, _, startDepth = Water.At(origin, 0)
		local above = startDepth == nil or startDepth < 0
		local previous, before = 0, origin

		if startSurface and not above and falling(0) > 0 then
			return self:_entry(Vector3.new(origin.X, startSurface, origin.Z), 0, falling(0))
		end

		while previous < horizon do
			local time = math.min(previous + arc.Step, horizon)
			local point = at(time)
			local share = self:_sweep(before, point, params)
			local surface, _, depth = Water.At(point, 0)
			local entered = above and depth ~= nil and depth >= 0 and falling(time) > 0

			if entered then
				local _, _, lastDepth = Water.At(before, 0)
				local crossing = if lastDepth and depth and depth - lastDepth > 1e-4 then -lastDepth / (depth - lastDepth) else 1

				if share and share < crossing then
					return { Kind = "Ground", Time = previous + (time - previous) * share, Point = before:Lerp(point, share) }
				end

				local enterAt = previous + (time - previous) * crossing
				local spot = Vector3.new(point.X, surface :: number, point.Z)

				return self:_entry(spot, enterAt, falling(enterAt))
			end

			if share then
				return { Kind = "Ground", Time = previous + (time - previous) * share, Point = before:Lerp(point, share) }
			end

			above = depth == nil or depth < 0
			previous, before = time, point
		end

		return nil
	end

	function SwimHandler:_entry(spot: Vector3, time: number, sinking: number): Types.Landing
		local kind: Types.LandingKind = if self:_roomAt(spot) then "Water" else "Shallow"

		return { Kind = kind, Time = time, Point = spot, Sinking = sinking }
	end
end
