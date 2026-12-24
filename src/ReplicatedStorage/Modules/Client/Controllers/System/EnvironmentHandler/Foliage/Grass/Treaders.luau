--[[@
	**Treaders**: mobs heavy enough to push grass aside and flatten it (`MobTreads`, set by `MobService`)
	- **A walker with length:** `Axis` runs from the middle of the body to its front, `Wide` is how far it reaches past a player's feet to either side
	- **Speed** is measured from where it was, since a replicated mob's velocity reads 0
]]
local Config = require("../../Config")
local Types = require("../../Types")

local Treaders = {}

local HEIGHT = "MobRootHeight"
local LENGTH = "MobBodyHalfLength"
local RADIUS = "MobBodyRadius"
local STEEP = 12
local WINDOW = 0.1

type Seen = { At: number, Position: Vector3, Velocity: Vector3 }

local seen: { [Model]: Seen } = setmetatable({}, { __mode = "k" }) :: any
local list: { Types.Walker } = {}

local function velocityOf(model: Model, position: Vector3, now: number): Vector3
	local last = seen[model]

	if not last then
		seen[model] = { At = now, Position = position, Velocity = Vector3.zero }
		return Vector3.zero
	end

	if now - last.At >= WINDOW then
		last.Velocity = (position - last.Position) / (now - last.At)
		last.At, last.Position = now, position
	end

	return last.Velocity
end

function Treaders.Gather(at: Vector3): { Types.Walker }
	table.clear(list)

	local world = workspace:FindFirstChild("World")
	local live = world and world:FindFirstChild("Live")
	local now = os.clock()

	for _, model in if live then live:GetChildren() else {} do
		if not model:IsA("Model") or not model:GetAttribute(Config.Grass.Treads) then continue end

		local root = model.PrimaryPart
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 or (root.Position - at).Magnitude > Config.Grass.TreadReach then continue end

		local velocity = velocityOf(model, root.Position, now)
		local look = root.CFrame.LookVector

		table.insert(list, {
			Character = model,
			Root = root,
			Feet = root.Position - Vector3.new(0, model:GetAttribute(HEIGHT) or 0, 0),
			Speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude,
			Grounded = math.abs(velocity.Y) < STEEP,
			Local = false,
			Axis = Vector3.new(look.X, 0, look.Z) * (model:GetAttribute(LENGTH) or 0),
			Wide = math.max((model:GetAttribute(RADIUS) or 0) - 1, 0),
		})
	end

	return list
end

return Treaders
