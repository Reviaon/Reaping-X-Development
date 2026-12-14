local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Config = require("./Config")

local Stretcher = {}

type Plan = RetrievalLibrary.Plan

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

function Stretcher.Reach(plan: Plan, stow: CFrame): number
	return math.max(plan.Hover.Y + stow.Y - (plan.Ground.Y + Config.Cable.Rest), 0)
end

function Stretcher.Out(plan: Plan, now: number, reach: number): number
	if now <= plan.Settled or now >= plan.Raised then return 0 end
	if now < plan.Lowered then return reach * smooth((now - plan.Settled) / math.max(plan.Lowered - plan.Settled, 1e-3)) end
	if now < plan.Grabbed then return reach end

	return reach * (1 - smooth((now - plan.Grabbed) / math.max(plan.Raised - plan.Grabbed, 1e-3)))
end

function Stretcher.Frame(heli: CFrame, stow: CFrame, out: number, reach: number, acceleration: Vector3, rest: CFrame): CFrame
	local stowed = heli * stow
	if out <= 1e-3 then return stowed end

	local cable = Config.Cable
	local level = Vector3.new(acceleration.X, 0, acceleration.Z)
	local swing = -level * cable.Swing * out

	if swing.Magnitude > cable.MaxSwing then
		swing = swing.Unit * cable.MaxSwing
	end

	local pin = if reach > 0 and cable.Pin > 0 then smooth((out - (reach - cable.Pin)) / cable.Pin) else 0
	local look = stowed.LookVector:Lerp(rest.LookVector, pin) * Vector3.new(1, 0, 1)
	local position = (stowed.Position - Vector3.yAxis * out + swing):Lerp(rest.Position - Vector3.yAxis * reach, pin)
	local share = if reach > 0 then math.clamp(out / reach, 0, 1) else 1
	local hanging = if look.Magnitude > 1e-3 then CFrame.lookAt(position, position + look.Unit) else CFrame.new(position)

	return stowed.Rotation:Lerp(hanging.Rotation, share) + position
end

return Stretcher
