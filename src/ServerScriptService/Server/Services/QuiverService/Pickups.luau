local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Config = require("./Config")
local Types = require("./Types")

type Shot = Types.Shot
type Take = (player: Player) -> boolean

local Pickups = {}

local lying: { [Shot]: BasePart } = {}

function Pickups.Remove(shot: Shot)
	local arrow = lying[shot]
	if not arrow then return end

	lying[shot] = nil
	arrow:Destroy()
end

local function lay(shot: Shot, take: Take, place: (arrow: BasePart) -> CFrame): BasePart?
	Pickups.Remove(shot)

	local template = ProjectileService.Template(shot.Model)
	if not template or shot.Taken then return nil end

	local pickup = AmmoService.Config.Pickup
	local arrow = template:Clone()
	arrow.Name = pickup.Tag
	arrow.Anchored = true
	arrow.CanCollide = false
	arrow.CanQuery = false
	arrow.CanTouch = false
	arrow.Massless = true
	arrow.CFrame = place(arrow)
	arrow:SetAttribute(pickup.Shot, shot.Id)

	lying[shot] = arrow

	arrow.Destroying:Once(function()
		if lying[shot] == arrow then
			lying[shot] = nil
		end
	end)

	CollectionService:AddTag(arrow, pickup.Tag)

	Jloader.GetService("PickupService"):Offer(arrow, {
		Kind = Config.Pickup,
		Item = template.Name,
		Lifetime = Config.Lifetime,

		Give = function(player: Player): boolean
			if shot.Taken or lying[shot] ~= arrow or not take(player) then return false end

			shot.Taken = true

			return true
		end,
	})

	return arrow
end

function Pickups.Drop(shot: Shot, position: Vector3, take: Take)
	local ground = Jloader.GetService("PickupService"):Ground(position, Config.DropScatter)
	if not ground then return end

	local along = ground.LookVector
	local centre = ground.Position + ground.UpVector * Config.DropLift

	lay(shot, take, function(arrow: BasePart): CFrame
		local half = math.max(arrow.Size.X, arrow.Size.Y, arrow.Size.Z) / 2
		return ProjectileService.Place(arrow, centre + along * half, along)
	end)
end

function Pickups.Stick(shot: Shot, result: RaycastResult, at: number, take: Take)
	local hit = result.Instance

	if not hit:IsDescendantOf(workspace) then
		Pickups.Drop(shot, result.Position, take)
		return
	end

	local arrow = lay(shot, take, function(part: BasePart): CFrame
		return ProjectileService.Stuck(part, result.Position, ProjectileService.VelocityAt(shot, at))
	end)

	if not arrow or not hit:IsA("BasePart") or hit:IsA("Terrain") then return end

	if not hit.Anchored then
		arrow.Anchored = false

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hit
		weld.Part1 = arrow
		weld.Parent = arrow
	end

	local gone = hit.AncestryChanged:Connect(function()
		if not hit:IsDescendantOf(workspace) and lying[shot] == arrow then
			Pickups.Drop(shot, arrow.Position, take)
		end
	end)

	arrow.Destroying:Once(function()
		gone:Disconnect()
	end)
end

return Pickups
