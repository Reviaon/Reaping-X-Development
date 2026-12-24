--[[@
	**Scent**: the trail every living player leaves on the ground, for mobs that hunt by it (`Brain/Prowl`)
	- **A mark** every `Step` studs, gone after `Life` seconds; standing still keeps the last one fresh, so someone camped can be smelled
	- **Broken by water:** nothing is laid while wading or swimming, so a river ends a trail. Nothing is laid in the start area either
	- **Read as a trail:** `Near` finds the newest mark within reach, `Next` the one laid after it, `Air` the closest fresh one far off
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Bounds = require("./Bounds")
local Config = require("@self/Config")
local Perception = require("../Senses/Perception")

export type Mark = { Position: Vector3, At: number }

local Scent = {}

local FEET = Vector3.new(0, 2.5, 0)

local trails: { [Model]: { Mark } } = {}
local running = false

local function lay(character: Model, now: number)
	local root = Perception.RootOf(character)
	if not root then return end

	local trail = trails[character]
	local last = trail and trail[#trail]
	local position = root.Position

	if last and (last.Position - position).Magnitude < Config.Step then
		last.At = now
		return
	end

	if Bounds.OffLimits(position) or Jloader.GlobalFunctions.Water.Submerged(position - FEET) then return end

	if not trail then
		trail = {}
		trails[character] = trail
	end

	table.insert(trail, { Position = position, At = now })

	if #trail > Config.Most then
		table.remove(trail, 1)
	end
end

local function fade(now: number)
	for character, trail in trails do
		while trail[1] and now - trail[1].At > Config.Life do
			table.remove(trail, 1)
		end

		if #trail == 0 or not character.Parent then
			trails[character] = nil
		end
	end
end

function Scent.Near(position: Vector3, reach: number, skip: (Model) -> boolean): (Model?, Mark?)
	local owner, newest = nil, nil

	for character, trail in trails do
		if skip(character) then continue end

		for index = #trail, 1, -1 do
			local mark = trail[index]
			if newest and mark.At <= newest.At then break end

			if (mark.Position - position).Magnitude <= reach then
				owner, newest = character, mark
				break
			end
		end
	end

	return owner, newest
end

function Scent.Next(owner: Model, mark: Mark): Mark?
	for _, other in trails[owner] or {} :: { Mark } do
		if other.At > mark.At then return other end
	end

	return nil
end

function Scent.Air(position: Vector3, reach: number, fresh: number, skip: (Model) -> boolean): Vector3?
	local closest, distance = nil, reach
	local now = os.clock()

	for character, trail in trails do
		local mark = trail[#trail]
		if not mark or now - mark.At > fresh or skip(character) then continue end

		local away = (mark.Position - position).Magnitude

		if away <= distance then
			closest, distance = mark.Position, away
		end
	end

	return closest
end

function Scent.Run()
	if running then return end
	running = true

	task.spawn(function()
		while true do
			local now = os.clock()

			for _, player in Players:GetPlayers() do
				local character = player.Character

				if character and Perception.IsValidTarget(character) then
					lay(character, now)
				end
			end

			fade(now)
			task.wait(Config.Interval)
		end
	end)
end

return Scent
