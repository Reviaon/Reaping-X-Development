local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Types = require("./Types")

local Relay = {}

local service = nil
local sent: Types.Sent = { Yaw = 0, Pitch = 0, At = 0 }

local function relay()
	if not service then
		local ok, found = pcall(Jloader.GetService, "LookService")
		service = if ok then found else nil
	end

	return service
end

function Relay.Look(root: BasePart, direction: Vector3): Vector2
	local along = root.CFrame:VectorToObjectSpace(direction.Unit)
	local yaw = math.deg(math.atan2(-along.X, -along.Z))
	local pitch = math.deg(math.asin(math.clamp(direction.Unit.Y, -1, 1)))

	return Vector2.new(math.round(yaw), math.round(pitch))
end

function Relay.Send(look: Vector2)
	local send = Config.Send
	local now = os.clock()
	local since = now - sent.At
	local moved = math.max(math.abs(look.X - sent.Yaw), math.abs(look.Y - sent.Pitch))

	if since < send.Interval or moved == 0 then return end
	if moved < send.Step and since < send.Settle then return end

	local signals = relay()
	if not signals or not signals.Look then return end

	sent.Yaw, sent.Pitch, sent.At = look.X, look.Y, now
	signals.Look:Fire(look.X, look.Y)
end

return Relay
