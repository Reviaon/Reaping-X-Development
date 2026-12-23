local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Air = require("./Air")
local Config = require("./Config")
local Engulf = require("./Engulf")
local Types = require("./Types")

local StatusService = Jloader.GlobalFunctions.StatusService

local Burns = {}

local burning: { [Model]: Types.Burning } = {}
local cooled: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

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

local function pieceOf(victim: Model, at: (string | Vector3)?): Fire.Piece?
	local named = if typeof(at) == "string" then Fire.Parts.Find(victim, at) else nil
	if named then return named end

	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart

	return (Fire.Parts.Nearest(victim, if typeof(at) == "Vector3" then at else root.Position))
end

function Burns.Wet(root: BasePart): boolean
	return Fire.Wet(root.Position + Vector3.yAxis * Config.Water)
end

function Burns.Each(): { [Model]: Types.Burning }
	return burning
end

function Burns.Is(victim: Model): boolean
	return burning[victim] ~= nil
end

function Burns.Safe(victim: Model): boolean
	return os.clock() - (cooled[victim] or -math.huge) < Config.Touch.Safe
end

function Burns.Start(victim: Model, at: (string | Vector3)?, seconds: number?, by: Model?): boolean
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	local root = victim:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") or Burns.Wet(root) then return false end

	local piece = pieceOf(victim, at)
	if not piece or Fire.Wet(Fire.Parts.Frame(piece).Position) then return false end

	local name, now = piece.Name, os.clock()
	local known: Types.Burning = burning[victim] or { Humanoid = humanoid, Root = root, Parts = {}, Next = now + Config.Burn.Interval, Engulfed = false }
	local part = known.Parts[name]
	local ends = now + (seconds or Config.Burn.Seconds)

	if part then
		part.Ends = math.max(part.Ends, ends)
		part.Spreads = part.Spreads or now + Config.Spread.After
	else
		known.Parts[name] = { Ends = ends, Spreads = now + Config.Spread.After }
	end

	known.By = by or known.By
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
	local known = burning[victim]
	if not known then return end

	burning[victim] = nil
	cooled[victim] = os.clock()
	Engulf.End(victim, known)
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
	if not known or known.Engulfed then return end

	local names = {}

	for name in known.Parts do
		table.insert(names, name)
	end

	table.sort(names, function(a, b)
		return known.Parts[a].Ends < known.Parts[b].Ends
	end)

	for index = 1, math.min(#names, Config.Burn.Roll) do
		known.Parts[names[index]] = nil
	end

	settle(victim, known, os.clock(), true)
end

local function dry(victim: Model, name: string): boolean
	local piece = Fire.Parts.Find(victim, name)

	return piece ~= nil and not Fire.Wet(Fire.Parts.Frame(piece).Position)
end

local function spread(victim: Model, known: Types.Burning, now: number): boolean
	local caught: { [string]: Types.Part } = {}

	for name, part in known.Parts do
		if not part.Spreads or now < part.Spreads then continue end

		part.Spreads = nil

		local to = Fire.Parts.Next(victim, name, known.Parts)

		if to and not known.Parts[to] and dry(victim, to) then
			caught[to] = { Ends = part.Ends }
		end
	end

	for name, part in caught do
		known.Parts[name] = part
	end

	return next(caught) ~= nil
end

local function take(victim: Model, known: Types.Burning, ends: number)
	for name in known.Parts do
		local to = Fire.Parts.Next(victim, name, known.Parts)

		if to and not known.Parts[to] and dry(victim, to) then
			known.Parts[to] = { Ends = ends }
			return
		end
	end
end

local function grip(victim: Model, known: Types.Burning, now: number): boolean
	local settings = Config.Grip

	if known.Engulfed or count(known.Parts) < settings.Parts or not victim:FindFirstChild("Torso") then
		known.Grips = nil
		return false
	end

	local due = known.Grips or now + settings.Every
	known.Grips = due

	if now < due then return false end

	known.Grips = now + settings.Every

	for _, part in known.Parts do
		part.Ends = math.max(part.Ends, now + settings.Keep)
	end

	take(victim, known, now + settings.Keep)

	return true
end

local function dampen(victim: Model, known: Types.Burning): boolean
	local out = false

	for name in known.Parts do
		if not dry(victim, name) then
			known.Parts[name] = nil
			out = true
		end
	end

	return out
end

local function sear(victim: Model, humanoid: Humanoid, damage: number)
	victim:SetAttribute(Fire.Config.Seared, math.max(humanoid.Health - damage, 0))
	humanoid:TakeDamage(damage)
end

local function hurt(victim: Model, known: Types.Burning, now: number)
	if known.By and known.By ~= victim then
		Jloader.GetService("KillService"):Credit(known.By, victim)
	end

	if not known.Engulfed then
		sear(victim, known.Humanoid, Config.Burn.Damage + Config.Burn.Extra * (count(known.Parts) - 1))
		return
	end

	for _, part in known.Parts do
		part.Ends = math.max(part.Ends, now + Config.Grip.Keep)
	end

	Engulf.Blacken(victim)
	sear(victim, known.Humanoid, Engulf.Damage(known))
end

function Burns.Step(now: number)
	for victim, known in burning do
		if not victim:IsDescendantOf(workspace) or known.Humanoid.Health <= 0 or Burns.Wet(known.Root) then
			Burns.Stop(victim)
			continue
		end

		local changed = dampen(victim, known)
		changed = spread(victim, known, now) or changed
		changed = grip(victim, known, now) or changed

		if not known.Engulfed and Engulf.Whole(victim, known) then
			Engulf.Begin(victim, known)
		end

		if now >= known.Next then
			known.Next += Config.Burn.Interval
			hurt(victim, known, now)
			changed = changed or known.Engulfed
		end

		settle(victim, known, now, changed)
	end
end

function Burns.Weather(delta: number, now: number)
	for victim, known in burning do
		local rain = Air.At(known.Root.Position + Vector3.yAxis * 2).Rain
		if rain <= 0 then continue end

		for _, part in known.Parts do
			part.Ends -= rain * Config.Weather.Body * delta
		end

		settle(victim, known, now, true)
	end
end

return Burns
