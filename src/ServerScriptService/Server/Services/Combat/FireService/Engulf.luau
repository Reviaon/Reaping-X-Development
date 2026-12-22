local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Config = require("./Config")
local Types = require("./Types")

local StatusService = Jloader.GlobalFunctions.StatusService

local Engulf = {}

local function heading(root: BasePart): Vector3
	local moving = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	return if moving.Magnitude > 2 then moving.Unit else root.CFrame.LookVector
end

function Engulf.Whole(victim: Model, known: Types.Burning): boolean
	if not victim:FindFirstChild("Torso") then return false end

	for _, piece in Fire.Parts.All(victim) do
		if not known.Parts[piece.Name] then return false end
	end

	return true
end

function Engulf.Begin(victim: Model, known: Types.Burning)
	local settings = Config.Engulf
	local stagger = settings.Stagger

	known.Engulfed = true
	StatusService:SetStatus(victim, settings.Status, true, settings.Ragdoll, Config.Source)

	Jloader.GetService("CombatService"):ApplyFinisher(victim, heading(known.Root), {
		speed = stagger.speed,
		lift = stagger.lift,
		spin = stagger.spin,
		ragdoll = settings.Ragdoll,
		recovery = 0,
	})
end

function Engulf.End(victim: Model, known: Types.Burning)
	if known.Engulfed then
		known.Engulfed = false
		StatusService:RemoveStatus(victim, Config.Engulf.Status, Config.Source)
	end
end

local function darken(color: Color3): Color3
	local kept = Config.Engulf.Soot
	return Color3.new(color.R * kept, color.G * kept, color.B * kept)
end

function Engulf.Blacken(victim: Model)
	for _, item in victim:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("SurfaceAppearance") then
			item.Color = darken(item.Color)
		elseif item:IsA("Shirt") or item:IsA("Pants") then
			item.Color3 = darken(item.Color3)
		end
	end
end

function Engulf.Damage(known: Types.Burning): number
	return known.Humanoid.MaxHealth * Config.Burn.Interval / Config.Engulf.Seconds
end

return Engulf
