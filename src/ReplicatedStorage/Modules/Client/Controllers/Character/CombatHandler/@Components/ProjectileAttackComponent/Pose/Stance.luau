local Config = require("../Config")
local Types = require("../Types")
local Weapon = require("../Weapon")

local Stance = {}

function Stance.Of(controller, projectile): Types.Stance?
	local stances = projectile.stances
	local Character = controller.Character
	if typeof(stances) ~= "table" or not Character then return nil end

	for _, stance in stances do
		if typeof(stance) == "table" and typeof(stance.status) == "string"
			and controller.StatusService:CheckStatuses(Character, { [stance.status] = true })
		then
			return stance
		end
	end

	return nil
end

function Stance.Name(controller, projectile): string?
	local stance = Stance.Of(controller, projectile)

	return if stance then stance.status else nil
end

function Stance.Direction(controller): Types.Direction?
	local Humanoid = controller.Humanoid
	local Root = controller.HumanoidRootPart
	if not Humanoid or not Root then return nil end

	local move = Humanoid.MoveDirection
	if move.Magnitude < Config.Stance.MinMove then return nil end

	local flat = Root.CFrame:VectorToObjectSpace(move)
	local fromForward = math.deg(math.atan2(math.abs(flat.X), math.abs(flat.Z)))

	if fromForward >= 90 - Config.Stance.SideAngle then
		return if flat.X > 0 then "Right" else "Left"
	end

	return if flat.Z < 0 then "Forward" else "Backward"
end

function Stance.Clip(id: string, projectile, stance: Types.Stance?, key: string, direction: Types.Direction?): string
	if stance then
		local moving = direction and stance.moving and stance.moving[key]

		if typeof(moving) == "string" then return moving end
		if typeof(moving) == "table" and typeof(moving[direction]) == "string" then return moving[direction] end

		local named = stance.animations and stance.animations[key]
		if typeof(named) == "string" then return named end
	end

	return Weapon.AnimationName(id, projectile, key)
end

function Stance.Speed(Character: Model?, projectile, stance: Types.Stance?, key: string): number
	local speeds = stance and stance.speeds
	local base = speeds and speeds[key]

	if typeof(base) == "number" and base > 0 then
		return base * Weapon.TierSpeed(Character, projectile, key)
	end

	return Weapon.Speed(Character, projectile, key)
end

function Stance.Under(stance: Types.Stance?, key: string?): boolean
	if not stance or not key or typeof(stance.under) ~= "table" then return false end

	return table.find(stance.under, key) ~= nil
end

function Stance.Priority(stance: Types.Stance?, key: string): Enum.AnimationPriority
	return if Stance.Under(stance, key) then Config.OverPriority else Config.Priority
end

return Stance
