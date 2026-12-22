--[[@
	**Path**: where a shot is at any moment, worked out rather than simulated, so the server and every client agree with nothing sent
	- **Drag** (`shot.Drag`, a share of its speed lost a second) slows it as it goes, so far shots fall steeper; without it, it flies a plain arc
	- **`Reach`** is how long it takes to cover a distance; **`Sag`** is how far it has fallen by then. **`Lead`** puts them together: the way to send it to meet a moving point
]]
local Path = {}

local function eased(drag: number?, t: number): (number, number)
	if not drag or drag <= 0 then return t, 0.5 * t * t end

	local along = (1 - math.exp(-drag * t)) / drag

	return along, (t - along) / drag
end

function Path.At(shot, t: number): Vector3
	local along, fallen = eased(shot.Drag, t)
	return shot.Origin + shot.Direction * (shot.Speed * along) + shot.Gravity * fallen
end

function Path.VelocityAt(shot, t: number): Vector3
	local along = eased(shot.Drag, t)
	local kept = if shot.Drag and shot.Drag > 0 then math.exp(-shot.Drag * t) else 1

	return shot.Direction * (shot.Speed * kept) + shot.Gravity * along
end

function Path.Reach(shot, distance: number): number
	local drag = shot.Drag
	if not drag or drag <= 0 then return distance / shot.Speed end

	return -math.log(math.max(1 - drag * distance / shot.Speed, 0.05)) / drag
end

function Path.Sag(shot, t: number): Vector3
	local _, fallen = eased(shot.Drag, t)
	return shot.Gravity * fallen
end

function Path.Lead(shot, position: Vector3, velocity: Vector3): Vector3
	local point = position

	for _ = 1, 3 do
		local flight = Path.Reach(shot, (point - shot.Origin).Magnitude)
		point = position + velocity * flight - Path.Sag(shot, flight)
	end

	return (point - shot.Origin).Unit
end

return Path
