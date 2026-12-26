--[[@
	**Drops**: the real thing a shot leaves behind, lying in the world to be picked up
	- **Built and handed over** by its `PickupService` kind; each shot leaves at most one, and it's taken at most once
	- **Stuck** where it hit, welded to anything that moves; if what it's in goes, it falls
	- **Fallen** it lies flat, like any other pickup
	- Each is tagged with its shot's id, so clients drop their own copy of it (`LandedHandler`)
]]
local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Lay = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Lay")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("./Config")
local Types = require("./Types")

type Shot = Types.Shot

local Drops = {}

local LANDED = ProjectileService.Config.Landed

local lying: { [Shot]: PVInstance } = {}

local function pickups()
	return Jloader.GetService("PickupService")
end

function Drops.Remove(shot: Shot)
	local instance = lying[shot]
	if not instance then return end

	lying[shot] = nil
	instance:Destroy()
end

local function leave(shot: Shot, place: (instance: PVInstance) -> ()): PVInstance?
	Drops.Remove(shot)

	local drop = shot.Drop
	if not drop or shot.Taken then return nil end

	local made = pickups():Make(drop.Kind, drop.Item, drop.Details)
	if not made then return nil end

	local instance: PVInstance = made.Instance

	place(instance)
	instance:SetAttribute(LANDED.Shot, shot.Id)
	lying[shot] = instance

	instance.Destroying:Once(function()
		if lying[shot] == instance then
			lying[shot] = nil
		end
	end)

	CollectionService:AddTag(instance, LANDED.Tag)

	local offered = pickups():Offer(instance, {
		Kind = drop.Kind,
		Item = drop.Item,
		Label = made.Label,
		Details = made.Details or drop.Details,
		Lifetime = drop.Lifetime,

		Give = function(player: Player, character: Model): boolean
			if shot.Taken or lying[shot] ~= instance or not made.Give(player, character) then return false end

			shot.Taken = true

			return true
		end,
	})

	return if offered then instance else nil
end

function Drops.Fall(shot: Shot, position: Vector3, scatter: number?)
	local kept = shot.Drop ~= nil and shot.Drop.Kept == true
	local surface = pickups():Ground(position, scatter) or (if kept then pickups():Ground(shot.Origin) else nil)

	if not surface then
		Drops.Remove(shot)
		return
	end

	leave(shot, function(instance: PVInstance)
		pickups():Lay(instance, surface)
	end)
end

function Drops.Float(shot: Shot, point: Vector3, heading: Vector3)
	local look = if heading.Magnitude > 1e-3 then heading.Unit else Vector3.xAxis

	leave(shot, function(instance: PVInstance)
		pickups():Lay(instance, CFrame.lookAt(point, point + look))
	end)
end

function Drops.Rest(shot: Shot, result: RaycastResult, velocity: Vector3)
	leave(shot, function(instance: PVInstance)
		pickups():Lay(instance, Lay.Surface(result, velocity))
	end)
end

local function beside(result: RaycastResult): Vector3
	return result.Position + result.Normal * Config.Clearance
end

function Drops.High(result: RaycastResult): boolean
	local ground = pickups():Ground(beside(result))
	return ground == nil or result.Position.Y - ground.Position.Y > Config.MaxHeight
end

--@ Down through water to the bed under it
function Drops.Sink(shot: Shot, point: Vector3, heading: Vector3)
	local settings = ProjectileService.Config.Rebound
	local bed = Water.Bed(point, settings.Bed)

	if not bed then
		Drops.Fall(shot, point)
		return
	end

	task.delay(bed.Distance / settings.Sink, function()
		if not shot.Lodged then
			Drops.Rest(shot, bed, heading)
		end
	end)
end

function Drops.FallFrom(shot: Shot, result: RaycastResult)
	Drops.Fall(shot, beside(result))
end

function Drops.Lying(shot: Shot): PVInstance?
	return lying[shot]
end

local function stick(shot: Shot, result: RaycastResult, direction: Vector3, depth: number?): PVInstance?
	local hit = result.Instance

	if not hit:IsDescendantOf(workspace) then
		Drops.Fall(shot, result.Position, Config.Scatter)
		return nil
	end

	local stuck: BasePart? = nil

	leave(shot, function(instance: PVInstance)
		if not instance:IsA("BasePart") then
			pickups():Lay(instance, CFrame.new(result.Position))
			return
		end

		pickups():Still(instance)
		instance.CFrame = ProjectileService.Stuck(instance, result.Position, direction, depth)
		stuck = instance
	end)

	local part = stuck :: BasePart?
	if not part or lying[shot] ~= part then return lying[shot] end
	if not hit:IsA("BasePart") or hit:IsA("Terrain") then return part end

	if not hit.Anchored then
		part.Anchored = false

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hit
		weld.Part1 = part
		weld.Parent = part
	end

	local gone = hit.AncestryChanged:Connect(function()
		if not hit:IsDescendantOf(workspace) and lying[shot] == part then
			Drops.Fall(shot, part.Position, Config.Scatter)
		end
	end)

	part.Destroying:Once(function()
		gone:Disconnect()
	end)

	return part
end

function Drops.Stick(shot: Shot, result: RaycastResult, at: number)
	stick(shot, result, ProjectileService.VelocityAt(shot, at), ProjectileService.DepthOf(shot, result))
end

function Drops.Pin(shot: Shot, result: RaycastResult, direction: Vector3): PVInstance?
	return stick(shot, result, direction, shot.Impale or shot.Depth)
end

return Drops
