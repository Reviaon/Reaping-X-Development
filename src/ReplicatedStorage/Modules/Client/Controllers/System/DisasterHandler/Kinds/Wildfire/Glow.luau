--[[@
	**Glow**: the light the front throws, as a few lights that last as long as it does
	- Each keeps to a cell until that burns out, then **moves on** to the nearest one no other light has
	- One with nothing near enough **fades out, moves and fades in**, so what it lights is never cut off
]]
local RunService = game:GetService("RunService")

local Config = require("./Config")
local Types = require("./Types")

local Glow = {}

type Lamp = {
	Host: Attachment,
	Light: PointLight,
	Spot: Types.Spot?,
	Level: number,
	Seed: number,
}

local lamps: { Lamp } = {}
local running: RBXScriptConnection? = nil

local function build(seed: number): Lamp
	local host = Instance.new("Attachment")
	host.Name = "WildfireGlow"

	local light = Instance.new("PointLight")
	light.Color = Config.Glow.Color
	light.Range = Config.Glow.Reach
	light.Brightness = 0
	light.Parent = host
	host.Parent = workspace.Terrain

	return { Host = host, Light = light, Spot = nil, Level = 0, Seed = seed * 37.3 }
end

local function above(spot: Types.Spot): Vector3
	return (spot.Ground :: Vector3) + Vector3.yAxis * Config.Glow.Lift
end

local function nearest(lamp: Lamp, spots: { Types.Spot }, taken: { [Types.Spot]: boolean }): Types.Spot?
	if lamp.Level <= 0 then
		for _, spot in spots do
			if not taken[spot] then return spot end
		end

		return nil
	end

	local best, least = nil, Config.Glow.Hop

	for _, spot in spots do
		local away = (above(spot) - lamp.Host.WorldPosition).Magnitude

		if not taken[spot] and away < least then
			best, least = spot, away
		end
	end

	return best
end

local function step(elapsed: number)
	local settings = Config.Glow
	local now = os.clock()
	local left = false

	for _, lamp in lamps do
		local spot = lamp.Spot
		local change = elapsed / settings.Fade
		lamp.Level = math.clamp(lamp.Level + (if spot then change else -change), 0, 1)

		if spot then
			lamp.Host.WorldPosition = lamp.Host.WorldPosition:Lerp(above(spot), 1 - math.exp(-elapsed * settings.Follow))
		end

		local waver = 1 - settings.Flicker * math.clamp(0.5 + math.noise(now * settings.Pace, lamp.Seed), 0, 1)
		lamp.Light.Brightness = settings.Brightness * waver * lamp.Level * lamp.Level * (3 - 2 * lamp.Level)
		left = left or spot ~= nil or lamp.Level > 0
	end

	if left then return end

	for _, lamp in lamps do
		lamp.Host:Destroy()
	end

	table.clear(lamps)

	if running then
		running:Disconnect()
		running = nil
	end
end

function Glow.Aim(spots: { Types.Spot })
	if not running then
		if #spots == 0 then return end

		for index = 1, Config.Glow.Lights do
			lamps[index] = build(index)
		end

		running = RunService.PreRender:Connect(step)
	end

	local taken: { [Types.Spot]: boolean } = {}

	for _, lamp in lamps do
		local spot = lamp.Spot

		if spot and table.find(spots, spot) then
			taken[spot] = true
		else
			lamp.Spot = nil
		end
	end

	for _, lamp in lamps do
		if lamp.Spot then continue end

		local spot = nearest(lamp, spots, taken)
		if not spot then continue end

		if lamp.Level <= 0 then
			lamp.Host.WorldPosition = above(spot)
		end

		lamp.Spot = spot
		taken[spot] = true
	end
end

function Glow.End()
	Glow.Aim({})
end

return Glow
