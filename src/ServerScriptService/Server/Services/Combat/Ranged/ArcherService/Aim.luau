--[[@
	**Aim**: who an archer shoots at, and how it stands to do it
	- **`Target`** is the nearest living player in range
	- **`Point`** is where the shot should go by: the current pass beside the target's head, led by their movement
	- **`Stand`** turns the body and pitches the arms so the held arrow points down the shot
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")

local Config = require("./Config")
local Types = require("./Types")

type Archer = Types.Archer

local Aim = {}

function Aim.Target(archer: Archer): BasePart?
	local best, nearest = Config.Range, nil

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		if not head or not head:IsA("BasePart") or not Jloader.GlobalFunctions.StatusService:IsAlive(character) then continue end

		local distance = (head.Position - archer.Root.Position).Magnitude

		if distance < best then
			best, nearest = distance, head
		end
	end

	return nearest
end

function Aim.Muzzle(archer: Archer): Vector3
	local shoulder = Vector3.yAxis * Config.Shoulder
	return archer.Root.CFrame * (CFrame.Angles(archer.Pitch, 0, 0) * (Config.Muzzle - shoulder) + shoulder)
end

function Aim.Shot(archer: Archer, head: BasePart): (Vector3, Vector3, Vector3)
	local origin = Aim.Muzzle(archer)
	local pass = archer.Mode.Passes[archer.Pass]
	local toward = head.Position - origin
	local right = toward:Cross(Vector3.yAxis)
	right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis

	local point = head.Position + right * pass.X + Vector3.yAxis * pass.Y
	local shot = ProjectileService.NewShot(origin, toward, CombatConfig:ResolveRanged(archer.Weapon), archer.Model)

	return origin, ProjectileService.Lead(shot, point, head.AssemblyLinearVelocity), point
end

function Aim.Clear(archer: Archer, origin: Vector3, point: Vector3): boolean
	local params = ProjectileService.Params({ Shooter = archer.Model }, { archer.Model.Parent :: Instance })
	return workspace:Raycast(origin, point - origin, params) == nil
end

local function facing(archer: Archer): AlignOrientation?
	local existing = archer.Root:FindFirstChild(Config.Facing)
	if existing and existing:IsA("AlignOrientation") then return existing end

	local attachment = Jloader.GlobalFunctions.PhysicsService.ImpulseAttachment(archer.Root)
	if not attachment then return nil end

	local orientation = Instance.new("AlignOrientation")
	orientation.Name = Config.Facing
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.Attachment0 = attachment
	orientation.MaxTorque = math.huge
	orientation.Responsiveness = Config.Responsiveness
	orientation.Enabled = false
	orientation.Parent = archer.Root

	return orientation
end

function Aim.Stand(archer: Archer, direction: Vector3)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	local orientation = facing(archer)
	if not orientation or flat.Magnitude < 1e-3 then return end

	orientation.CFrame = CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(0, -math.rad(Config.Yaw), 0)
	orientation.Enabled = true

	archer.Pitch = math.asin(math.clamp(direction.Unit.Y, -1, 1)) - math.rad(Config.Pitch)
	archer.Model:SetAttribute("ProjectilePitch", math.round(math.deg(archer.Pitch) * 10) / 10)
end

function Aim.Relax(archer: Archer)
	local orientation = archer.Root:FindFirstChild(Config.Facing)

	if orientation and orientation:IsA("AlignOrientation") then
		orientation.Enabled = false
	end

	archer.Pitch = 0
	archer.Model:SetAttribute("ProjectilePitch", 0)
end

return Aim
