--[[@
	**Wildfire**: the front as patches of fire that catch where they stand, burn out and leave smoke
	- **Near** the camera it is flames a body can be measured against; **far** off, fewer and bigger ones up through the trees; over both, a wall of smoke seen from anywhere in the arena, and a few lights
	- Nothing slides along the ground: it moves because the next cell catches (`Cells`)
]]
local Lighting = game:GetService("Lighting")

local DayClock = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/DayClock")
local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")

local Cells = require("@self/Cells")
local Config = require("@self/Config")
local DisasterTypes = require("../Types")
local Glow = require("@self/Glow")
local Roar = require("@self/Roar")
local Types = require("@self/Types")

local Wildfire = {}

local lit: { [string]: { [Types.Spot]: Types.Lit } } = {}
local shownFor: number? = nil
local random = Random.new()

local function visuals(): Instance
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Visuals") or workspace
end

local function open(layer: Types.Layer, spot: Types.Spot): Types.Lit?
	local frame = CFrame.new(spot.Ground :: Vector3) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0) * CFrame.new(0, layer.Lift, 0)
	local scale = if layer.Scale then random:NextNumber(layer.Scale.Min, layer.Scale.Max) else 1
	local flame = Flames.Take(layer.Look, if layer.Size then visuals() else workspace.Terrain, frame, scale, 1)
	if not flame then return nil end

	if layer.Size and flame.Root:IsA("BasePart") then
		flame.Root.Size = layer.Size
	end

	Flames.Catch(flame)

	return { Flame = flame, Spot = spot, Began = os.clock() }
end

local function draw(name: string, layer: Types.Layer, spots: { Types.Spot }, night: number)
	local shown = lit[name] or {}
	local wanted: { [Types.Spot]: boolean } = {}
	lit[name] = shown

	for _, spot in spots do
		wanted[spot] = true
	end

	for spot, entry in shown do
		if not wanted[spot] then
			shown[spot] = nil
			Flames.Drop(entry.Flame, layer.Leaves)
		end
	end

	for _, spot in spots do
		local entry = shown[spot] or open(layer, spot)
		if not entry then continue end

		shown[spot] = entry
		Flames.Strength(entry.Flame, 0.3 + 0.7 * (os.clock() - entry.Began) / Config.Grow)

		if layer.Glow then
			Flames.Shade(entry.Flame, night)
		end
	end
end

local function clear()
	for name, shown in lit do
		for _, entry in shown do
			Flames.Drop(entry.Flame, Config.Layers[name].Leaves)
		end
	end

	table.clear(lit)
	Cells.Forget()
end

function Wildfire.Step(plan: DisasterTypes.Plan, definition: DisasterTypes.Definition, elapsed: number)
	if shownFor ~= plan.Warn then
		clear()
		shownFor = plan.Warn
	end

	local now = workspace:GetServerTimeNow()
	local night = if DayClock.TimeAt(DayClock.Now() or Lighting.ClockTime) == "Night" then 1 else 0
	local ear: Types.Spot? = nil

	for name, layer in Config.Layers do
		local spots = Cells.Alight(name, layer, plan, definition, now)
		local first = spots[1]
		draw(name, layer, spots, night)

		if first and table.find(Config.Roar.Layers, name) and (not ear or first.Away < ear.Away) then
			ear = first
		end
	end

	Glow.Aim(Cells.Alight("Glow", Config.Glow, plan, definition, now))
	Roar.Step(ear and ear.Ground, elapsed, now - plan.Warn)
end

function Wildfire.End()
	shownFor = nil
	clear()
	Glow.End()
	Roar.End()
end

return Wildfire
