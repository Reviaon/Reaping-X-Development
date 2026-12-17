local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")

local Config = require("./Config")

local Contact = {}

local struck: { [Model]: number } = {}
local inside: { [Model]: Vector3 } = {}

local function knock(character: Model, towards: Vector3)
	if Jloader.GetService("CombatService"):ApplyFinisher(character, towards, Config.Contact.Launch) then return end

	Jloader.GlobalFunctions.StatusService:ApplyStatus(character, "IsStunned", true, Config.Contact.Stun)

	local KnockbackService = Jloader.GlobalFunctions.KnockbackService
	local recipe = KnockbackService.Build(character, towards, Config.Contact.Knock, nil)
	if not recipe then return end

	Jloader.GetService("CombatService").Knockback:FireAll(character, recipe)
	KnockbackService.Apply(character, recipe)
end

local function check(service, character: Model, centre: Vector3, radius: number, now: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return end

	local offset = root.Position - centre
	local gap = radius - offset.Magnitude
	local contact = Config.Contact

	if gap > contact.Reach + contact.Safe then
		inside[character] = root.Position
	end

	if gap > contact.Reach then return end

	if not Border.Holds(gap) then
		local last = inside[character]
		if not last then return end

		character:PivotTo(root.CFrame.Rotation + last)
		offset = last - centre
		gap = radius - offset.Magnitude
	end
	if struck[character] and now - struck[character] < contact.Cooldown then return end

	struck[character] = now

	local outward = if offset.Magnitude > 1e-3 then offset.Unit else Vector3.yAxis
	local point = centre + outward * radius
	local towards = Vector3.new(-offset.X, 0, -offset.Z)

	humanoid:TakeDamage(if gap < 0 then contact.Outside else contact.Damage)

	if towards.Magnitude > 1e-3 and humanoid.Health > 0 then
		knock(character, towards.Unit)
	end

	service.Pulse:FireAll(point, "Body", 1)
	service.Touched:Fire(character, point)
end

function Contact.Follow(service)
	local elapsed = 0

	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < Config.Contact.Poll then return end
		elapsed = 0

		local centre, radius = Border.At()
		if not centre or not radius then return end

		local now = os.clock()

		for _, player in Players:GetPlayers() do
			local character = player.Character

			if character then
				check(service, character, centre, radius, now)
			end
		end

		for character in struck do
			if not character.Parent then
				struck[character] = nil
			end
		end

		for character in inside do
			if not character.Parent then
				inside[character] = nil
			end
		end
	end)
end

return Contact
