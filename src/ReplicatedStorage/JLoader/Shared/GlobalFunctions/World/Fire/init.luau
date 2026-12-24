--[[@
	**Fire**: where fires are, read the same way by the server and every client
	- **A fire** is any Part or Attachment in the workspace tagged `Config.Tag`: the campfire's flame, a torch's wick
	- **Nearest** is the closest one to a point; **Crossing** is how far along a step a shot meets one
	- **`Touches`** is whether a piece of a body is in the flames themselves, which is much tighter than where an arrow can be lit
	- **`Parts`** names the pieces of a body that burn
	- **`Kind`** is set on the ones each client draws (a burning bush, a torch); the rest have their own flame in the model
	- **Out:** a fire that burnt out or was put out keeps its tag, but only `Cold` finds it; `Relights` is whether it has fuel left
	- **`Wet`** is whether a point is in water that puts fire out, swum in or not
	- **`Stock`** gives a model's fires that many seconds of fuel; without any, they never burn down
	- **`Mark`** gives them a smoke signal, by look; `Signal` reads it
	- **`IsSear`** is whether a health change was only the burn ticking, so a burning body flinches at hits alone
	- **Strip** puts out a model that shouldn't burn: a campfire still being carried or placed
]]
local CollectionService = game:GetService("CollectionService")

local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("@self/Config")
local Parts = require("@self/Parts")
local Types = require("@self/Types")

export type Piece = Types.Piece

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

function Fire.Kind(source: Instance): string?
	local kind = source:GetAttribute(Config.Kind)
	return if typeof(kind) == "string" then kind else nil
end

function Fire.Signal(source: Instance): string?
	local look = source:GetAttribute(Config.Signal)
	return if typeof(look) == "string" then look else nil
end

function Fire.IsBrush(source: Instance): boolean
	return Fire.Kind(source) == Config.Brush.Kind
end

local function within(brush: BasePart, piece: Types.Piece): boolean
	local half = brush.Size / 2 * Vector3.new(Config.Brush.Share, Config.Brush.Height, Config.Brush.Share)
	local middle = brush.CFrame * CFrame.new(0, half.Y - brush.Size.Y / 2, 0)
	local at = middle:PointToObjectSpace(Parts.Frame(piece).Position)

	return Parts.Gap(piece, middle * at:Max(-half):Min(half)) <= Config.Brush.Reach
end

function Fire.Touches(source: Instance, piece: Types.Piece): boolean
	if source:IsA("BasePart") and Fire.IsBrush(source) then return within(source, piece) end

	local touch = Fire.Touch(source)
	if touch <= 0 then return false end
	if not source:IsA("BasePart") then return Parts.Gap(piece, Fire.Middle(source)) <= touch end

	for _, height in Config.Core do
		if Parts.Gap(piece, source.Position + Vector3.yAxis * height) <= touch then return true end
	end

	return false
end

function Fire.IsOut(source: Instance): boolean
	return source:GetAttribute(Config.Out) ~= nil
end

function Fire.Relights(source: Instance): boolean
	local fuel = source:GetAttribute(Config.Fuel)
	return Fire.IsOut(source) and (typeof(fuel) ~= "number" or fuel > 0)
end

function Fire.Left(source: Instance, now: number): number
	local ends = source:GetAttribute(Config.Ends)
	return if typeof(ends) == "number" then ends - now else math.huge
end

local function tagged(accept: (Instance) -> boolean): { Instance }
	local found = {}

	for _, source in CollectionService:GetTagged(Config.Tag) do
		if source:IsDescendantOf(workspace) and accept(source) then
			table.insert(found, source)
		end
	end

	return found
end

local function lit(source: Instance): boolean
	return not Fire.IsOut(source)
end

function Fire.IsDrawn(source: Instance): boolean
	return CollectionService:HasTag(source, Config.Tag) and source:IsDescendantOf(workspace) and not Fire.IsOut(source)
end

function Fire.All(): { Instance }
	return tagged(function()
		return true
	end)
end

function Fire.Sources(): { Instance }
	return tagged(lit)
end

function Fire.Cold(): { Instance }
	return tagged(Fire.Relights)
end

function Fire.Closest(sources: { Instance }, point: Vector3, reach: number, besides: Instance?): (Instance?, number)
	local best, nearest = nil, reach

	for _, source in sources do
		local distance = (Fire.Middle(source) - point).Magnitude

		if distance <= nearest and not (besides and source:IsDescendantOf(besides)) then
			best, nearest = source, distance
		end
	end

	return best, nearest
end

function Fire.Nearest(point: Vector3, reach: number, besides: Instance?): (Instance?, number)
	return Fire.Closest(Fire.Sources(), point, reach, besides)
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

local function stamp(model: Instance, attribute: string, value: any)
	for _, descendant in model:GetDescendants() do
		if CollectionService:HasTag(descendant, Config.Tag) then
			descendant:SetAttribute(attribute, value)
		end
	end
end

function Fire.Stock(model: Instance, seconds: number)
	stamp(model, Config.Fuel, seconds)
end

function Fire.Mark(model: Instance, look: string)
	stamp(model, Config.Signal, look)
end

function Fire.Strip<T>(model: T & Instance): T
	for _, descendant in model:GetDescendants() do
		if CollectionService:HasTag(descendant, Config.Tag) then
			descendant:Destroy()
		end
	end

	return model
end

local function quenched(point: Vector3): boolean
	for _, part in CollectionService:GetTagged(Config.Quench) do
		if not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then continue end

		local at, half = part.CFrame:PointToObjectSpace(point), part.Size / 2

		if math.abs(at.X) <= half.X and math.abs(at.Z) <= half.Z and at.Y <= half.Y and at.Y >= half.Y - Config.QuenchDepth then return true end
	end

	return false
end

function Fire.Wet(point: Vector3): boolean
	return Water.Submerged(point) or quenched(point)
end

function Fire.IsLit(character: Instance?): boolean
	return character ~= nil and character:GetAttribute(Config.Lit) == true
end

function Fire.IsSear(character: Instance, health: number): boolean
	local seared = character:GetAttribute(Config.Seared)
	return typeof(seared) == "number" and math.abs(seared - health) < 0.01
end

function Fire.IsBurning(character: Instance?): boolean
	return character ~= nil and character:GetAttribute(Config.Status) == true
end

return Fire
