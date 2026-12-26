local Clips = require("./Clips")
local Config = require("./Config")
local Ground = require("./Surface/Ground")
local Sounds = require("./Sounds")
local Types = require("./Types")

local Walls = {}

local Settings = Config.Walls

--@ A body on a wall, told by its clip, which reaches every client: a step as each foot takes the wall
function Walls.Step(watch: Types.Watch)
	if watch.Humanoid:GetState() ~= Enum.HumanoidStateType.PlatformStanding then
		watch.WallAt = nil
		watch.WallTaken = nil
		return
	end

	local track, clip = Clips.Playing(watch.Humanoid, Settings.Clips)

	if not track or not clip then
		watch.WallAt = nil
		watch.WallTaken = nil
		return
	end

	local now = track.TimePosition
	local last = if watch.WallClip == clip then watch.WallAt else nil
	watch.WallAt = now
	watch.WallClip = clip

	if not last then return end

	for _, plant in clip.Plants do
		local name, at = plant.Leg, plant.At
		local passed = if now >= last then last < at and at <= now else track.Looped and (at > last or at <= now)
		if not passed then continue end

		for _, foot in watch.Feet do
			if foot.Leg.Name ~= name then continue end

			local ground = Ground.Ahead(foot.Leg.Position, watch.Root.CFrame.LookVector * Settings.Reach)

			if not ground then continue end

			if clip.Lands and not watch.WallTaken then
				Sounds.Feet(foot.Leg, ground, clip.Lands)
			else
				Sounds.Step(foot.Leg, ground, clip.Speed)
			end

			watch.WallTaken = true
		end
	end
end

return Walls
