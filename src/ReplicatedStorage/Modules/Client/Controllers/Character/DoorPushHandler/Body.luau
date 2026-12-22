local Config = require("./Config")
local Held = require("./Held")
local Smooth = require("./Smooth")
local Types = require("./Types")

local Body = {}

function Body.new(root: BasePart, torso: Instance): Types.Body?
	local joint = Held.new(root, Config.Body.Joint)
	if not joint then return nil end

	local hips: { Types.Held } = {}

	for _, name in Config.Body.Hips do
		local hip = Held.new(torso, name)

		if hip then
			table.insert(hips, hip)
		end
	end

	return { Root = joint, Hips = hips }
end

local function turned(sign: number, help: number, age: number, pulls: boolean, drawn: number): (CFrame, number)
	local settings, times = Config.Body, Config.Times

	local driven = Smooth((age - times.Out) / (times.Touch + settings.Seconds - times.Out))
	local drive = if pulls then settings.Drive else -settings.Drive
	local wound = settings.Wind * Smooth(age / times.Out)
	local yaw = help * Smooth(age / times.Touch) * (1 - drawn) + math.lerp(wound, drive, driven)
	local lean = driven * (if pulls then settings.Back else -settings.Lean)

	return CFrame.new(settings.Waist)
		* CFrame.Angles(0, -math.rad(yaw) * sign, 0)
		* CFrame.Angles(math.rad(lean), 0, 0)
		* CFrame.new(-settings.Waist), yaw
end

function Body.Help(help: number, bearing: number, dt: number): number
	local settings = Config.Body
	local excess = bearing - math.clamp(bearing, settings.Easy.Min, settings.Easy.Max)
	local goal = math.clamp(excess, -settings.Turn, settings.Turn)

	return help + (goal - help) * (1 - math.exp(-settings.Rate * dt))
end

function Body.Step(body: Types.Body, root: BasePart, sign: number, help: number, age: number, pulls: boolean, drawn: number, weight: number): (CFrame, number)
	local joint = body.Root.Joint
	local base = Held.Read(body.Root)
	local before = joint.C0 * base * joint.C1:Inverse()
	local turn, yaw = turned(sign, help, age, pulls, drawn)
	local after = before * CFrame.identity:Lerp(turn, weight)

	Held.Write(body.Root, joint.C0:Inverse() * after * joint.C1)

	local undo = after:Inverse() * before

	for _, hip in body.Hips do
		local seat = hip.Joint.C0
		Held.Write(hip, seat:Inverse() * undo * seat * Held.Read(hip))
	end

	return root.CFrame * after, yaw * weight
end

function Body.Drop(body: Types.Body)
	Held.Drop(body.Root)

	for _, hip in body.Hips do
		Held.Drop(hip)
	end
end

return Body
