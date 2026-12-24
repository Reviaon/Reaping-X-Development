--[[@
	**WindFronts**: gusts that travel over the ground, the same on every client
	- **One field for everything:** foliage leans harder, wind lines appear, leaves come loose, dust lifts and the air gets louder where a front is passing, so they all agree
	- **Nothing is sent:** the field is noise read at server time, moving along the sky's steady heading (`Aim`, called by `EnvironmentHandler/Atmosphere/Sky`)
	- **Reading it:** take `Clock()` once per step and pass it to `At(x, z, clock)`, which gives 0 in a lull to 1 in the heart of a gust
	- **Shelters** (`Shelter(list)`): walled rounds gusts barely reach, each keeping its `Share`; `Calm(x, z)` gives that share anywhere, and `At` already counts it
	- **No jump:** Luau's noise repeats every 256 cells, so the clock wraps there unseen
]]
local Config = require("@self/Config")
local Types = require("@self/Types")

local WindFronts = {}

local ahead = Vector3.xAxis
local shelters: { Types.Shelter } = {}

function WindFronts.Aim(heading: Vector3)
	local level = Vector3.new(heading.X, 0, heading.Z)

	if level.Magnitude > 1e-3 then
		ahead = level.Unit
	end
end

function WindFronts.Heading(): Vector3
	return ahead
end

function WindFronts.Clock(): number
	return (workspace:GetServerTimeNow() * Config.Speed / Config.Length) % Config.Period
end

function WindFronts.Shelter(list: { Types.Shelter })
	shelters = list
end

function WindFronts.Calm(x: number, z: number): number
	local least = 1

	for _, shelter in shelters do
		local ox, oz = x - shelter.Position.X, z - shelter.Position.Z
		local out = math.sqrt(ox * ox + oz * oz) - shelter.Radius

		if out < Config.Edge then
			least = math.min(least, shelter.Share + (1 - shelter.Share) * math.max(out, 0) / Config.Edge)
		end
	end

	return least
end

function WindFronts.At(x: number, z: number, clock: number): number
	local headX, headZ = ahead.X, ahead.Z
	local along = (x * headX + z * headZ) / Config.Length - clock
	local across = (z * headX - x * headZ) / Config.Width
	local share = (math.noise(along, across, Config.Seed) - Config.Low) / (Config.High - Config.Low)

	if share <= 0 then return 0 end

	local calm = if #shelters > 0 then WindFronts.Calm(x, z) else 1
	if share >= 1 then return calm end

	return share * share * (3 - 2 * share) * calm
end

return WindFronts
