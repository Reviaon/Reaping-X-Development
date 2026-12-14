local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Types = require("../Types")

local Slosh = {}

type Rest = { Origin: CFrame, Centre: Vector3, Angle: number }

local rests: { [BasePart]: Rest } = {}
local axis: Vector3? = nil

local function restOf(part: BasePart): Rest?
	local rest = rests[part]
	if rest then return rest end

	local top = Jloader.GlobalFunctions.Water.Top(part)
	if not top then return nil end

	local made = { Origin = part.CFrame, Centre = top.Centre, Angle = 0 }
	rests[part] = made

	return made
end

local function steer(wind: Vector3, deltaTime: number, slosh: Types.SurfSlosh): Vector3
	local wanted = Vector3.yAxis:Cross(wind)
	if wanted.Magnitude < 1e-3 then return axis or Vector3.xAxis end

	wanted = wanted.Unit

	local current = axis
	if not current then
		axis = wanted
		return wanted
	end

	if current:Dot(wanted) < 0 then
		wanted = -wanted
	end

	local blended = current:Lerp(wanted, math.clamp(slosh.Follow * deltaTime, 0, 1))
	local turned = if blended.Magnitude > 1e-3 then blended.Unit else wanted
	axis = turned

	return turned
end

function Slosh.Step(deltaTime: number, strength: number, wind: Vector3, settings: Types.SurfSettings)
	local slosh = settings.Slosh
	local turn = steer(wind, deltaTime, slosh)
	local phase = workspace:GetServerTimeNow() / slosh.Period * math.pi * 2
	local angle = math.rad(slosh.Angle) * strength * math.sin(phase)

	for _, part in Jloader.GlobalFunctions.Water.Parts() do
		local rest = restOf(part)
		if not rest or math.abs(angle - rest.Angle) < math.rad(slosh.Step) then continue end

		rest.Angle = angle
		part.CFrame = CFrame.new(rest.Centre) * CFrame.fromAxisAngle(turn, angle) * CFrame.new(-rest.Centre) * rest.Origin
	end
end

function Slosh.Reset()
	for part, rest in rests do
		if part.Parent then
			part.CFrame = rest.Origin
		end
	end

	table.clear(rests)
	axis = nil
end

return Slosh
