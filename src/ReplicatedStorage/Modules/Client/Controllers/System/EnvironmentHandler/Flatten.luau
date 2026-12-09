local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")
local Types = require("./Types")

local Flatten = {}

local Attributes = EnvironmentLibrary.Attributes

local crushed: { [Types.Blade]: boolean } = {}

local function ease(t: number): number
	return t * t * (3 - 2 * t)
end

local function squash(age: number): (number, boolean)
	local settings = Config.Grass

	if age < 0 then return 0, false end
	if age < settings.FlatFall then return ease(age / settings.FlatFall), false end

	age -= settings.FlatFall
	if age < settings.FlatHold then return 1, false end

	age -= settings.FlatHold
	if age < settings.FlatRise then return 1 - ease(age / settings.FlatRise), false end

	return 0, true
end

local function apply(blade: Types.Blade, amount: number)
	local settings = Config.Grass
	local height = blade.Size.Y * (1 - (1 - settings.Flat) * amount)
	local rest = CFrame.new(blade.Base + Vector3.new(0, height / 2, 0)) * blade.Turn
	local dark = Color3.new(blade.Tint.R * settings.Dark, blade.Tint.G * settings.Dark, blade.Tint.B * settings.Dark)

	blade.Squash = amount
	blade.Rest = rest
	blade.Local = CFrame.new(blade.Base):ToObjectSpace(rest)
	blade.ShownX, blade.ShownZ = 0, 0
	blade.Part.Size = Vector3.new(blade.Size.X, height, blade.Size.Z)
	blade.Part.CFrame = rest

	local color = blade.Tint:Lerp(dark, amount)

	if blade.Look then
		blade.Look.Color = color
	else
		blade.Part.Color = color
	end
end

local function mark(blade: Types.Blade)
	local stamp = blade.Part:GetAttribute(Attributes.Trampled)

	if type(stamp) == "number" then
		blade.Since = stamp
		crushed[blade] = true
	end
end

function Flatten.Watch(blade: Types.Blade)
	blade.Watching = blade.Part:GetAttributeChangedSignal(Attributes.Trampled):Connect(function()
		mark(blade)
	end)

	mark(blade)
end

function Flatten.Forget(blade: Types.Blade)
	if blade.Watching then
		blade.Watching:Disconnect()
		blade.Watching = nil
	end

	crushed[blade] = nil
end

function Flatten.Step(now: number)
	local settle = Config.Grass.FlatStep

	for blade in crushed do
		local amount, done = squash(now - blade.Since)

		if done then
			crushed[blade] = nil
			apply(blade, 0)
		elseif math.abs(amount - blade.Squash) >= settle or (amount == 1 and blade.Squash ~= 1) then
			apply(blade, amount)
		end
	end
end

return Flatten
