--[[@
	**Peek**: leaning out to either side while aiming a weapon with `lean` (the bow)
	- **Q and E** held lean left and right; the last one pressed wins. They only count when pressed during the aim
	- **Q with A, S or D** is still the dodge, and never leans. `DiveComponent` reads `Ready` here to drop its forward roll
	- **Room:** a wall beside the archer stops the lean short, and the camera's step to the side with it
	- **The body** is posed by `LeanComponent`, which reads `Share` (-1 left, 1 right). Others get it from the server as an attribute
	- **Item prompts** are off meanwhile, since E is theirs
]]
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("../Config")
local Types = require("../Types")
local Weapon = require("../Weapon")

local Peek = {}

local settings = Config.Peek

local function scopeOf(controller): Types.Peek
	local peek = controller:Scope(settings.Scope)
	peek.Share = peek.Share or 0
	peek.Speed = peek.Speed or 0
	peek.Down = peek.Down or {}

	return peek
end

local function dodging(): boolean
	for _, key in settings.Dodge.With do
		if UserInputService:IsKeyDown(key) then return true end
	end

	return false
end

local function listen(peek: Types.Peek)
	local typing = UserInputService:GetFocusedTextBox() ~= nil

	for side, key in settings.Keys do
		local down = not typing and UserInputService:IsKeyDown(key)

		if down and not peek.Down[side] and peek.Ready and not (key == settings.Dodge.Key and dodging()) then
			peek.Side = side :: Types.Side
		elseif not down and peek.Side == side then
			peek.Side = nil
		end

		peek.Down[side] = down
	end

	if not peek.Ready then
		peek.Side = nil
	end
end

local function ready(peek: Types.Peek, on: boolean)
	if (peek.Ready == true) == on then return end

	peek.Ready = on
	ProximityPromptService.Enabled = not on
end

local function room(controller, root: BasePart, way: number): number
	local look = settings.Room
	local params = controller.ProjectileService.Params({ Shooter = controller.Character })
	local from = root.Position + Vector3.yAxis * look.Height
	local result = workspace:Spherecast(from, look.Radius, root.CFrame.RightVector * way * look.Reach, params)

	return if result then math.clamp((result.Distance - look.Skin) / look.Reach, 0, 1) else 1
end

local function view(controller, peek: Types.Peek)
	local handler = Jloader.GetHandler("CameraHandler")
	if not handler then return end

	local goal = 0

	if peek.Share ~= 0 then
		local look = settings.Camera
		local frame = workspace.CurrentCamera.CFrame
		local wanted = (if peek.Share < 0 then look.Left else look.Right) - handler.cameraOffsetSpring.Position.X
		local from = frame * Vector3.new(-(peek.View or 0), 0, 0)
		local way = frame.RightVector * wanted
		local open = 1

		if way.Magnitude > 1e-3 then
			local params = controller.ProjectileService.Params({ Shooter = controller.Character })
			local result = workspace:Spherecast(from, look.Radius, way, params)

			open = if result then math.clamp(result.Distance / way.Magnitude, 0, 1) else 1
		end

		goal = wanted * math.min(math.abs(peek.Share), open)
	end

	peek.View = goal
	handler:HoldOffset(settings.Scope, if goal == 0 then nil else Vector3.new(goal, 0, 0))
end

local function send(controller, peek: Types.Peek, goal: number)
	local relay = controller.RangedRelay
	local rounded = math.round(goal * settings.Send.Steps) / settings.Send.Steps
	local now = os.clock()

	if not relay or rounded == (peek.Sent or 0) then return end
	if rounded ~= 0 and now - (peek.SentAt or 0) < settings.Send.Interval then return end

	peek.Sent = rounded
	peek.SentAt = now
	relay.AimLean:Fire(rounded)
end

function Peek.Step(controller, projectile, dt: number)
	local peek = scopeOf(controller)
	local character, root = controller.Character, controller.HumanoidRootPart
	local able = projectile ~= nil and projectile.lean == true and root ~= nil
		and not Weapon.Cancelled(controller)
		and not controller.StatusService:CheckStatuses(character, settings.Off)

	ready(peek, able)
	listen(peek)

	local way = if peek.Side == "Left" then -1 elseif peek.Side == "Right" then 1 else 0
	local goal = if way ~= 0 and root then way * room(controller, root, way) else 0

	if controller.StatusService:CheckStatuses(character, settings.Snap) then
		peek.Share, peek.Speed = 0, 0
	else
		local pull = settings.Pull
		local step = math.min(dt, 1 / 30)

		peek.Speed += (pull * pull * (goal - peek.Share) - 2 * pull * peek.Speed) * step
		peek.Share += peek.Speed * step

		if goal == 0 and math.abs(peek.Share) + math.abs(peek.Speed) / pull < settings.Still then
			peek.Share, peek.Speed = 0, 0
		end
	end

	view(controller, peek)
	send(controller, peek, goal)
end

--@ How far to the side the lean has carried the shoulders, so a shot is checked for walls from where the archer really is
function Peek.Lead(controller, root: BasePart): Vector3
	return root.CFrame.RightVector * scopeOf(controller).Share * settings.Room.Reach
end

function Peek.Reset(controller)
	local peek = scopeOf(controller)

	ready(peek, false)
	peek.Share, peek.Speed = 0, 0
	peek.Side = nil
	peek.Sent, peek.SentAt = nil, nil
	peek.View = 0

	local handler = Jloader.GetHandler("CameraHandler")

	if handler then
		handler:HoldOffset(settings.Scope, nil)
	end
end

return Peek
