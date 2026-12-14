--[[@
	**Gusts**: local blasts of air pushing foliage outward from a point, on this client only (a helicopter's rotor wash)
	- **Posted by key:** `Gusts.Set(key, gust)` adds one (change its fields in place to move it), `Gusts.Clear(key)` removes it; nothing is sent anywhere
	- **Read by the foliage:** the grass (`EnvironmentHandler/Foliage/Grass`) treats each as a wide pusher, and `WindShake` leans its parts away from it, both only within their own reach of the camera
	- **A gust** (`Types.Gust`): `Position` on the ground, `Radius` it reaches along the ground, `Strength` (0 to 1) at its middle fading to nothing at the edge, `Height` above or below it that is reached, and `Flicker` (0 to 1) of turbulence
	- **Free when unused:** `Gusts.Any()` is false with none posted, so the foliage loops skip it
]]
local Types = require("@self/Types")

local Gusts = {}

local posted: { [any]: Types.Gust } = {}
local list: { Types.Gust } = {}

local function rebuild()
	table.clear(list)

	for _, gust in posted do
		table.insert(list, gust)
	end
end

function Gusts.Set(key: any, gust: Types.Gust)
	if posted[key] == gust then return end

	posted[key] = gust
	rebuild()
end

function Gusts.Clear(key: any)
	if posted[key] == nil then return end

	posted[key] = nil
	rebuild()
end

function Gusts.Any(): boolean
	return #list > 0
end

function Gusts.List(): { Types.Gust }
	return list
end

function Gusts.At(gust: Types.Gust, x: number, y: number, z: number, phase: number, clock: number): (number, number, number)
	local ox, oz = x - gust.Position.X, z - gust.Position.Z
	local away = math.sqrt(ox * ox + oz * oz)

	if away >= gust.Radius or away < 1e-3 or math.abs(y - gust.Position.Y) > gust.Height then return 0, 0, 0 end

	local fade = 1 - away / gust.Radius
	local churn = 1 - gust.Flicker * 0.5 * (1 + math.sin(clock * 9 + phase))
	local strength = gust.Strength * fade * churn

	return ox / away, oz / away, strength
end

return Gusts
