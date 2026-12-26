local Players = game:GetService("Players")

local Detail = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Detail")

local Body = require("./Body")
local Config = require("./Config")
local Gait = require("../../Gait")
local Types = require("./Types")

type Body = Types.Body

local Others = {}

local bodies: { [Model]: Body } = {}
local scanAt = 0

local function scan()
	local camera = workspace.CurrentCamera
	if not camera then return end

	local reach = Detail.Lerp(Config.Others.Range * Config.Others.LeastRange, Config.Others.Range)
	local near: { [Model]: boolean } = {}

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if player == Players.LocalPlayer or not character or not root or not root:IsA("BasePart") then continue end
		if (root.Position - camera.CFrame.Position).Magnitude > reach then continue end

		bodies[character] = bodies[character] or Body.Of(character)
		near[character] = true
	end

	for character, body in bodies do
		if near[character] and Body.Valid(body) then continue end

		if Body.Valid(body) then
			Body.Clear(body)
		end

		bodies[character] = nil
	end
end

local function upright(body: Body): boolean
	local speed = body.Velocity.Magnitude

	if speed > Config.Others.Most or body.Root.Anchored or body.Humanoid.Health <= 0 then return true end

	local state = body.Humanoid:GetState()

	if state == Enum.HumanoidStateType.PlatformStanding or state == Enum.HumanoidStateType.Physics then return true end

	for _, status in Config.Others.Upright do
		if body.Character:GetAttribute(status) == true then return true end
	end

	return false
end

local function turnOf(body: Body): number
	local speed = body.Velocity.Magnitude

	if speed < Config.Others.Least or speed > Config.Others.TurnUnder then
		body.Direction = nil
		return 0
	end

	local angle = Gait.Angle(body.Root.CFrame:VectorToObjectSpace(body.Velocity))
	body.Direction = Gait.Direction(angle, body.Direction)

	return Gait.Body(Gait.Turn(angle, body.Direction))
end

function Others.Step(dt: number)
	local now = os.clock()

	if now >= scanAt then
		scanAt = now + Config.Others.Rescan
		scan()
	end

	for character, body in bodies do
		if not Body.Valid(body) then
			bodies[character] = nil
			continue
		end

		Body.Measure(body, dt)

		local straight = upright(body)
		local goal = Body.Peeking(body, character:GetAttribute(Config.Peek.Attribute))
		local peek = body.Peek + (goal - body.Peek) * (1 - math.exp(-Config.Peek.Rate * dt))

		if goal == 0 and math.abs(peek) < Config.Peek.Still then
			peek = 0
		end

		Body.Lean(body, dt, straight, if straight then 0 else turnOf(body), peek)
	end
end

return Others
