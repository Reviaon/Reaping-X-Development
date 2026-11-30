local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")

local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Config = require("./Config")
local Landing = require("./Landing")
local Prompt = require("./Prompt")
local Types = require("./Types")

type Shot = Types.Shot
type Take = (player: Player) -> boolean

local Pickups = {}

local lying: { [Shot]: BasePart } = {}
local random = Random.new()

local function folder(): Instance
	local found: Instance = workspace

	for _, segment in Config.PickupFolder do
		found = found:FindFirstChild(segment) or found
	end

	return found
end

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

	Prompt.Offer(arrow, function(player: Player)
		local character = player.Character
		if shot.Taken or not character or lying[shot] ~= arrow or not Prompt.InReach(arrow, character) then return end
		if not take(player) then return end

		shot.Taken = true
		Pickups.Remove(shot)
	end)

	lying[shot] = arrow

	arrow.Destroying:Once(function()
		if lying[shot] == arrow then
			lying[shot] = nil
		end
	end)

	CollectionService:AddTag(arrow, pickup.Tag)
	arrow.Parent = folder()
	Debris:AddItem(arrow, Config.Lifetime)

	return arrow
end

function Pickups.Drop(shot: Shot, position: Vector3, take: Take)
	local angle = random:NextNumber(0, 2 * math.pi)
	local side = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local ground = Landing.Ground(position + side * random:NextNumber(0, Config.DropScatter))
	if not ground then return end

	local across = side:Cross(ground.Normal)
	local along = if across.Magnitude > 1e-3 then across.Unit else Vector3.xAxis
	local centre = ground.Position + ground.Normal * Config.DropLift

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
