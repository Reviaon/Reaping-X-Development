--[[@
	**Fire**: where fires are, read the same way by the server and every client
	- **A fire** is any Part or Attachment in the workspace tagged `Config.Tag`: the campfire's flame, a torch's wick
	- **Nearest** is the closest one to a point; **Crossing** is how far along a step a shot meets one
	- **`Touches`** is whether a piece of a body is in the flames themselves, which is much tighter than where an arrow can be lit
	- **`Parts`** names the pieces of a body that burn
	- **Strip** puts out a model that shouldn't burn: a campfire still being carried or placed
]]
local CollectionService = game:GetService("CollectionService")

local Config = require("@self/Config")
local Parts = require("@self/Parts")
local Types = require("@self/Types")

local Fire = { Config = Config, Parts = Parts }

function Fire.Middle(source: Instance): Vector3
	local position = if source:IsA("Attachment") then source.WorldPosition elseif source:IsA("BasePart") then source.Position else Vector3.zero
	return position + Vector3.yAxis * Config.Lift
end

function Fire.Radius(source: Instance): number
	local own = source:GetAttribute(Config.RadiusAttribute)
	return if typeof(own) == "number" then own else Config.Radius
end

function Fire.Touch(source: Instance): number
	local own = source:GetAttribute(Config.TouchAttribute)
	if typeof(own) == "number" then return own end

	return if source:IsA("Attachment") then Config.Touch.Attachment else Config.Touch.Part
end

function Fire.Touches(source: Instance, piece: Types.Piece): boolean
	local touch = Fire.Touch(source)
	if touch <= 0 then return false end
	if not source:IsA("BasePart") then return Parts.Gap(piece, Fire.Middle(source)) <= touch end

	for _, height in Config.Core do
		if Parts.Gap(piece, source.Position + Vector3.yAxis * height) <= touch then return true end
	end

	return false
end

function Fire.Sources(): { Instance }
	local found = {}

	for _, source in CollectionService:GetTagged(Config.Tag) do
		if source:IsDescendantOf(workspace) then
			table.insert(found, source)
		end
	end

	return found
end

function Fire.Nearest(point: Vector3, reach: number): (Instance?, number)
	local best, nearest = nil, reach

	for _, source in Fire.Sources() do
		local distance = (Fire.Middle(source) - point).Magnitude

		if distance <= nearest then
			best, nearest = source, distance
		end
	end

	return best, nearest
end

function Fire.Touching(point: Vector3): boolean
	local source, distance = Fire.Nearest(point, math.huge)
	return source ~= nil and distance <= Fire.Radius(source)
end

function Fire.Crossing(sources: { Instance }, a: Vector3, b: Vector3): number?
	local step = b - a
	local length = step.Magnitude
	if length < 1e-4 then return nil end

	local first: number? = nil

	for _, source in sources do
		local middle, radius = Fire.Middle(source), Fire.Radius(source)
		local along = (middle - a):Dot(step) / length
		local aside = (middle - a).Magnitude ^ 2 - along ^ 2
		if aside > radius ^ 2 then continue end

		local half = math.sqrt(radius ^ 2 - aside)
		if along + half < 0 or along - half > length then continue end

		local share = math.max(along - half, 0) / length

		if not first or share < first then
			first = share
		end
	end

	return first
end

function Fire.Strip<T>(model: T & Instance): T
	for _, descendant in model:GetDescendants() do
		if CollectionService:HasTag(descendant, Config.Tag) then
			descendant:Destroy()
		end
	end

	return model
end

function Fire.IsLit(character: Instance?): boolean
	return character ~= nil and character:GetAttribute(Config.Lit) == true
end

function Fire.IsBurning(character: Instance?): boolean
	return character ~= nil and character:GetAttribute(Config.Status) == true
end

return Fire
