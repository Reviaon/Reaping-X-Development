local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")
local Hit = require("@game/ReplicatedStorage/Modules/Effects/Combat/Hit")

local Blood = require("./Blood")
local Config = require("./Config")
local Impact = require("./Impact")
local Streak = require("./Streak")
local Types = require("./Types")
local Wake = require("./Wake")

local Rounds = {}

local flying: { [number]: Types.Flying } = {}
local doubted: { [number]: { Round: Types.Flying, Until: number } } = {}
local whizzedAt = 0

local function play(path: string, position: Vector3)
	Jloader.GlobalFunctions.SoundService:TryPlay(path, { Position = position })
end

local function advance(round: Types.Flying, travelled: number)
	round.Travelled = travelled
	Streak.Place(round.Streak, round.Path, travelled)
	Wake.Reach(round.Wake, travelled)
end

local function finish(number: number, now: number)
	local round = flying[number]
	if not round then return end

	flying[number] = nil
	Streak.End(round.Streak, now)
end

local function surface(point: Vector3, normal: Vector3): (Color3?, boolean)
	local params = RaycastParams.new()
	params.RespectCanCollide = true

	local result = workspace:Raycast(point + normal, normal * -2, params)
	if not result then return nil, false end

	local hit = result.Instance
	local metal = Config.Turret.Round.Metals[result.Material] == true

	return if hit:IsA("Terrain") then hit:GetMaterialColor(result.Material) else hit.Color, metal
end

local function strike(round: Types.Flying)
	local settings = Config.Turret.Round

	if round.Wet then
		ProjectileService.Splash(round.To, (round.To - round.From).Unit)
	elseif round.Normal then
		local color, metal = surface(round.To, round.Normal)

		Impact.Strike(round.To, round.Normal, round.Into)
		Hit.SpawnParticles(nil, settings.Ground, round.To, round.Normal, color)
		play(if metal then settings.Heard.Metal else settings.Heard.Ground, round.To)
	end
end

local function passes(from: Vector3, to: Vector3, point: Vector3, within: number): number?
	local line = to - from
	local along = (point - from):Dot(line.Unit)
	if along <= 0 or along > line.Magnitude then return nil end

	return if (from + line.Unit * along - point).Magnitude <= within then along else nil
end

local function placeOf(character: Model?, name: string): Vector3?
	local part = character and character:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part.Position else nil
end

local function whiz(round: Types.Flying, now: number)
	local passed = round.Passes
	if not passed then return end

	round.Passes = nil
	if now - whizzedAt < Config.Turret.Round.Whiz.Every then return end

	whizzedAt = now
	play(Config.Turret.Round.Heard.Whiz, (round.Path * CFrame.new(0, 0, -passed)).Position)
end

local function resolve(round: Types.Flying, now: number)
	whiz(round, now)
	strike(round)
end

function Rounds.Fire(number: number, from: Vector3, to: Vector3, normal: Vector3?, wet: boolean, target: Model?, into: Instance)
	if (to - from).Magnitude < 1 then return end

	local settings = Config.Turret.Round
	local now = os.clock()
	local path = CFrame.lookAt(from, to)
	local head = placeOf(Players.LocalPlayer.Character, "Head")
	local aimed = placeOf(target, "HumanoidRootPart")

	local round: Types.Flying = {
		Streak = Streak.Begin(path, into),
		Wake = Wake.Begin(path, now, into),
		Into = into,
		Path = path,
		Travelled = 0,
		From = from,
		To = to,
		Normal = normal,
		Wet = wet,
		StartedAt = now,
		Passes = if head then passes(from, to, head, settings.Whiz.Within) else nil,
		Doubted = aimed ~= nil and passes(from, to, aimed, settings.Doubt.Within) ~= nil,
	}

	flying[number] = round
end

function Rounds.Land(number: number, target: Model, point: Vector3, travel: Vector3)
	local round = flying[number]

	if round then
		local reached = (point - round.From):Dot((round.To - round.From).Unit)

		if reached > round.Travelled then
			advance(round, reached)
		end

		finish(number, os.clock())
	end

	doubted[number] = nil

	play(Config.Turret.Round.Heard.Body, Blood.Spew(target, point, travel))
end

function Rounds.Step()
	local now = os.clock()

	for number, round in flying do
		local distance = (round.To - round.From).Magnitude
		local travelled = math.min((now - round.StartedAt) * Carrier.Config.Round.Speed, distance)

		advance(round, travelled)

		if round.Passes and not round.Doubted and travelled >= round.Passes then
			whiz(round, now)
		end

		if travelled >= distance then
			finish(number, now)

			if round.Doubted then
				doubted[number] = { Round = round, Until = now + Config.Turret.Round.Doubt.Wait }
			else
				resolve(round, now)
			end
		end
	end

	for number, waiting in doubted do
		if now >= waiting.Until then
			doubted[number] = nil
			resolve(waiting.Round, now)
		end
	end

	Streak.Step(now)
	Wake.Step(now)
end

return Rounds
