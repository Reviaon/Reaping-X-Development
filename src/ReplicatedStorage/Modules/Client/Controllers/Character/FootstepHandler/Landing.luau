--[[@
	**Landing**: tells when a watched body comes back down on the ground, and how far
	- **Seen, not told:** a jump or a drop shows in the body itself, so every client hears every player's landing with nothing networked
	- **Counted from its highest point,** so a jump onto a ledge is as light as it looks, and a slope or a stair is none
	- **Not a landing:** a body that swims, climbs, lies limp or is moved by a scene (`Config.Landing.Barred`)
]]
local Config = require("./Config")
local Ground = require("./Surface/Ground")
local Stride = require("./Stride")
local Types = require("./Types")

local Landing = {}

local function barred(watch: Types.Watch): boolean
	if watch.Humanoid.Health <= 0 or watch.Humanoid:GetState() == Enum.HumanoidStateType.PlatformStanding then return true end

	for _, name in Config.Landing.Barred do
		if watch.Character:GetAttribute(name) then return true end
	end

	return false
end

local function nearest(watch: Types.Watch): (Types.Foot, number)
	local best, least = watch.Feet[1], math.huge

	for _, foot in watch.Feet do
		local floor = Ground.Height(Stride.Tip(foot.Leg))
		local height = if floor then Stride.Bottom(foot.Leg) - floor else math.huge

		if height < least then
			best, least = foot, height
		end
	end

	return best, least
end

local function airborne(watch: Types.Watch, moved: boolean): boolean
	if watch.Own then return watch.Humanoid.FloorMaterial == Enum.Material.Air end
	if not moved and not watch.Air then return false end

	local _, height = nearest(watch)

	return height > Config.Airborne
end

--@ The foot it came down on and the studs it dropped, on the frame it lands; else nothing.
function Landing.Of(watch: Types.Watch, now: number): (Types.Foot?, number)
	local height = watch.Root.Position.Y
	local moved = math.abs(height - watch.Height) > Config.Landing.Moved

	watch.Height = height

	if barred(watch) then
		watch.Air = nil
		return nil, 0
	end

	local air = watch.Air

	if airborne(watch, moved) then
		if air then
			air.Top = math.max(air.Top, height)
		else
			watch.Air = { Top = height, Since = now }
		end

		return nil, 0
	end

	if not air then return nil, 0 end
	watch.Air = nil

	local drop = air.Top - height
	if drop < Config.Landing.Drop.Min or now - air.Since < Config.Landing.Least then return nil, 0 end

	return (nearest(watch)), drop
end

return Landing
