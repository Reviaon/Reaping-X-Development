local Config = require("./Config")

local Pull = {}

type State = {
	Start: CFrame,
	Out: Vector3,
	Distance: number,
	Body: BasePart?,
	Last: Vector3,
	Fov: number,
	At: number,
}

local state: State? = nil

local function easeOut(value: number): number
	local x = math.clamp(value, 0, 1)
	return 1 - (1 - x) ^ 3
end

function Pull.Begin(camera: Camera, body: BasePart?)
	local start = camera.CFrame
	local target = if body then body.Position else camera.Focus.Position
	local away = start.Position - target

	state = {
		Start = start,
		Out = if away.Magnitude > 1e-3 then away.Unit else -start.LookVector,
		Distance = away.Magnitude,
		Body = body,
		Last = target,
		Fov = camera.FieldOfView,
		At = os.clock(),
	}
end

function Pull.Step(camera: Camera): boolean
	local pulling = state
	if not pulling then return false end

	local body = pulling.Body

	if body and body.Parent then
		pulling.Last = body.Position
	end

	local settings = Config.Pull
	local progress = easeOut((os.clock() - pulling.At) / settings.Time)
	local target = pulling.Last
	local hover = Config.Hover
	local clock = (os.clock() - pulling.At) * hover.Rate
	local drift = Vector3.new(math.noise(clock, 1.3), math.noise(clock, 5.1) * 0.5, math.noise(clock, 9.7)) * 2 * hover.Drift * progress
	local position = target + pulling.Out * (pulling.Distance + settings.Distance * progress) + Vector3.yAxis * settings.Lift * progress + drift

	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(position, target)
	camera.FieldOfView = pulling.Fov + settings.Fov * progress

	return true
end

function Pull.Stop(camera: Camera)
	local pulling = state
	if not pulling then return end

	state = nil
	camera.FieldOfView = pulling.Fov
	camera.CameraType = Enum.CameraType.Custom
end

return Pull
