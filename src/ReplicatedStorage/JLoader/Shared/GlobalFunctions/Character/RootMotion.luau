--[[@
	**RootMotion**: carries a body along the path its clip was animated on, bent so it lands where the game says
	- **`Path`:** where the root is through the clip, right (`X`), up (`Y`), back (`Z`) and turned (`Yaw`), from where it began. Clips are exported in place, so the travel lives here
	- **`Window`:** the stretch that is bent. What is missing across the floor is made up as the clip travels across it, and height as it rises, so a pull up still goes up before it goes over
	- **`Evaluate`** is a pure function of time; `new` holds a real body to it with rigid movers, on the clip's own clock
	- **`from`** pins the clip to the world, so its hands land on a real edge. The body keeps the speed it came with and is drawn onto the path from there, the longer the further off it is (`SETTLE`). The clip may be joined partway: set `track.TimePosition` before `Play`
	- Trimmed from Untitled Forest Game's JARVIS root motion: no loops, curves, events or modes, which nothing here uses
]]
local RunService = game:GetService("RunService")

export type Window = { From: number, To: number }

export type Path = {
	Length: number,
	Window: Window?,
	T: { number },
	X: { number },
	Y: { number },
	Z: { number },
	Yaw: { number },
}

export type Mover = {
	Playing: boolean,
	Play: (self: Mover, track: AnimationTrack) -> (),
	Destroy: (self: Mover) -> (),
}

local RootMotion = {}

local SETTLE = { Least = 0.14, Most = 0.26, Pace = 7 } --@ Seconds, and the least studs/s it is drawn at
local STEP = 1 / 60

local function between(path: Path, time: number): (number, number, number)
	local times = path.T
	local count = #times

	if time <= times[1] then return 1, 1, 0 end
	if time >= times[count] then return count, count, 0 end

	local low, high = 1, count

	while high - low > 1 do
		local middle = (low + high) // 2

		if times[middle] <= time then
			low = middle
		else
			high = middle
		end
	end

	return low, high, (time - times[low]) / math.max(times[high] - times[low], 1e-9)
end

local function mix(values: { number }, a: number, b: number, alpha: number): number
	return values[a] + (values[b] - values[a]) * alpha
end

function RootMotion.Point(path: Path, time: number): Vector3
	local a, b, alpha = between(path, time)

	return Vector3.new(mix(path.X, a, b, alpha), mix(path.Y, a, b, alpha), mix(path.Z, a, b, alpha))
end

function RootMotion.Sample(path: Path, time: number): CFrame
	local a, b, alpha = between(path, time)

	return CFrame.new(RootMotion.Point(path, time)) * CFrame.Angles(0, mix(path.Yaw, a, b, alpha), 0)
end

local function smooth(alpha: number): number
	local share = math.clamp(alpha, 0, 1)

	return share * share * (3 - 2 * share)
end

local function yawOf(look: Vector3): number
	return math.atan2(-look.X, -look.Z)
end

local function progress(path: Path, window: Window, time: number): (number, number)
	local across, up, acrossDone, upDone = 0, 0, 0, 0
	local last, lastAt = RootMotion.Point(path, window.From), window.From

	local function walk(to: number)
		local point = RootMotion.Point(path, to)
		local moved = point - last
		local flat, rise = Vector2.new(moved.X, moved.Z).Magnitude, math.abs(moved.Y)

		across += flat
		up += rise

		if to <= time then
			acrossDone += flat
			upDone += rise
		elseif lastAt < time then
			local part = RootMotion.Point(path, time) - last
			acrossDone += Vector2.new(part.X, part.Z).Magnitude
			upDone += math.abs(part.Y)
		end

		last, lastAt = point, to
	end

	for _, at in path.T do
		if at > window.From and at < window.To then
			walk(at)
		end
	end

	walk(window.To)

	local byTime = smooth((time - window.From) / (window.To - window.From))

	return if across > 1e-4 then math.min(acrossDone / across, 1) else byTime,
		if up > 1e-4 then math.min(upDone / up, 1) else byTime
end

function RootMotion.Evaluate(path: Path, start: CFrame, landing: CFrame?, time: number): CFrame
	local window = path.Window
	local plain = start * RootMotion.Sample(path, time)

	if not landing or not window or time <= window.From then return plain end

	local ending = start * RootMotion.Sample(path, window.To)
	local miss = landing.Position - ending.Position
	local turn = (yawOf(landing.LookVector) - yawOf(ending.LookVector) + math.pi) % (2 * math.pi) - math.pi

	if time >= window.To then
		return landing * RootMotion.Sample(path, window.To):Inverse() * RootMotion.Sample(path, time)
	end

	local across, up = progress(path, window, time)
	local turned = CFrame.Angles(0, turn * smooth((time - window.From) / (window.To - window.From)), 0) * plain.Rotation

	return CFrame.new(plain.Position + Vector3.new(miss.X * across, miss.Y * up, miss.Z * across)) * turned
end

function RootMotion.new(root: BasePart, path: Path, landing: CFrame?, from: CFrame?): Mover
	local instances: { Instance } = {}
	local connection: RBXScriptConnection? = nil
	local mover = { Playing = false }

	local function add(class: string): any
		local instance = Instance.new(class)
		table.insert(instances, instance)

		return instance
	end

	function mover.Destroy(self: Mover)
		self.Playing = false

		if connection then
			connection:Disconnect()
			connection = nil
		end

		for _, instance in instances do
			instance:Destroy()
		end

		table.clear(instances)
	end

	function mover.Play(self: Mover, track: AnimationTrack)
		self:Destroy()
		self.Playing = true

		local start = if from then from else root.CFrame
		local begun = track.TimePosition
		local joined = RootMotion.Evaluate(path, start, landing, begun)
		local short, turned = root.Position - joined.Position, root.CFrame.Rotation
		local velocity = root.AssemblyLinearVelocity
		local drift = velocity - (RootMotion.Evaluate(path, start, landing, begun + STEP).Position - joined.Position) / STEP
		local settle = math.clamp(short.Magnitude / math.max(velocity.Magnitude, SETTLE.Pace), SETTLE.Least, SETTLE.Most)

		local attachment = add("Attachment") :: Attachment
		attachment.Name = "@root_motion"
		attachment.Parent = root

		local position = add("AlignPosition") :: AlignPosition
		position.Mode = Enum.PositionAlignmentMode.OneAttachment
		position.Attachment0 = attachment
		position.RigidityEnabled = true
		position.Position = root.Position
		position.Parent = root

		local facing = add("AlignOrientation") :: AlignOrientation
		facing.Mode = Enum.OrientationAlignmentMode.OneAttachment
		facing.Attachment0 = attachment
		facing.RigidityEnabled = true
		facing.CFrame = root.CFrame.Rotation
		facing.Parent = root

		connection = RunService.PreSimulation:Connect(function()
			if not root.Parent or not track.IsPlaying or track.TimePosition >= path.Length then
				self:Destroy()
				return
			end

			local time = track.TimePosition
			local frame = RootMotion.Evaluate(path, start, landing, time)
			local gone = if from then math.clamp((time - begun) / settle, 0, 1) else 1
			local share = smooth(gone)

			position.Position = frame.Position + short * (1 - share) + drift * (settle * gone * (1 - gone) ^ 2)
			facing.CFrame = if share < 1 then turned:Lerp(frame.Rotation, share) else frame.Rotation
		end)
	end

	return mover
end

return RootMotion
