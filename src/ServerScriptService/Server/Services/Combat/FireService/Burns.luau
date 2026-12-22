local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("./Config")
local Types = require("./Types")

local StatusService = Jloader.GlobalFunctions.StatusService

local Burns = {}

local burning: { [Model]: Types.Burning } = {}

local function publish(victim: Model, known: Types.Burning)
	local now, clock = os.clock(), workspace:GetServerTimeNow()
	local parts, last = {}, now

	for name, part in known.Parts do
		parts[name] = clock + part.Ends - now
		last = math.max(last, part.Ends)
	end

	Fire.Parts.Write(victim, parts)
	StatusService:RemoveStatus(victim, Fire.Config.Status, Config.Source)
	StatusService:SetStatus(victim, Fire.Config.Status, true, last - now + Config.Poll, Config.Source)
end

local function count(parts: { [string]: Types.Part }): number
	local total = 0

	for _ in parts do
		total += 1
	end

	return total
end

local function nameOf(victim: Model, at: (string | Vector3)?): string?
	if typeof(at) == "string" and Fire.Parts.Find(victim, at) then return at end

	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart
	local piece = Fire.Parts.Nearest(victim, if typeof(at) == "Vector3" then at else root.Position)

	return if piece then piece.Name else nil
end

function Burns.Wet(root: BasePart): boolean
	return Water.Submerged(root.Position + Vector3.yAxis * Config.Water)
end

function Burns.Start(victim: Model, at: (string | Vector3)?, seconds: number?): boolean
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	local root = victim:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") or Burns.Wet(root) then return false end

	local name = nameOf(victim, at)
	if not name then return false end

	local now = os.clock()
	local known: Types.Burning = burning[victim] or { Humanoid = humanoid, Root = root, Parts = {}, Next = now + Config.Burn.Interval }
	local part = known.Parts[name]
	local ends = now + (seconds or Config.Burn.Seconds)

	if part then
		part.Ends = math.max(part.Ends, ends)
	else
		known.Parts[name] = { Ends = ends, Spreads = now + Config.Spread.After }
	end

	burning[victim] = known
	publish(victim, known)

	return true
end

function Burns.Left(victim: Model, name: string): number
	local known = burning[victim]
	local part = known and known.Parts[name]

	return if part then part.Ends - os.clock() else 0
end

function Burns.Stop(victim: Model)
	if not burning[victim] then return end

	burning[victim] = nil
	Fire.Parts.Write(victim, {})
	StatusService:RemoveStatus(victim, Fire.Config.Status, Config.Source)
end

local function settle(victim: Model, known: Types.Burning, now: number, changed: boolean)
	for name, part in known.Parts do
		if now >= part.Ends then
			known.Parts[name] = nil
			changed = true
		end
	end

	if next(known.Parts) == nil then
		Burns.Stop(victim)
	elseif changed then
		publish(victim, known)
	end
end

function Burns.Beat(victim: Model)
	local known = burning[victim]
	if not known then return end

	for _, part in known.Parts do
		part.Ends -= Config.Burn.Dive
	end

	settle(victim, known, os.clock(), true)
end

local function spread(victim: Model, known: Types.Burning, now: number): boolean
	local caught: { [string]: Types.Part } = {}

	for name, part in known.Parts do
		if not part.Spreads or now < part.Spreads then continue end

		part.Spreads = nil

		local to = Fire.Parts.Next(victim, name)

		if to and not known.Parts[to] then
			caught[to] = { Ends = part.Ends }
		end
	end

	for name, part in caught do
		known.Parts[name] = part
	end

	return next(caught) ~= nil
end

function Burns.Step(now: number)
	for victim, known in burning do
		if not victim:IsDescendantOf(workspace) or known.Humanoid.Health <= 0 or Burns.Wet(known.Root) then
			Burns.Stop(victim)
			continue
		end

		if now >= known.Next then
			known.Next += Config.Burn.Interval
			known.Humanoid:TakeDamage(Config.Burn.Damage + Config.Burn.Extra * (count(known.Parts) - 1))
		end

		settle(victim, known, now, spread(victim, known, now))
	end
end

return Burns
