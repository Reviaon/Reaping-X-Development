local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartCache = require("../../../World/PartCache")
local WeaponModelService = require("../../../Character/WeaponModelService")
local Config = require("../Config")

local Pool = {}

local pools = {}

function Pool.Folder(): Instance
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Visuals") or workspace
end

function Pool.Template(model: string?): BasePart?
	local folder = ReplicatedStorage.Storage.Models:FindFirstChild("Projectiles")
	local template = folder and model and folder:FindFirstChild(model)

	return if template and template:IsA("BasePart") then template else nil
end

local function thrownTemplate(weapon: string, tier: string?): BasePart?
	local piece = WeaponModelService.Build(weapon, tier)

	if piece and not piece:FindFirstChild(Config.Tip) then
		warn(`[ProjectileService] {weapon}'s {tier} model has no "{Config.Tip}" attachment, so it will fly sideways`)
	end

	return piece
end

function Pool.For(shot)
	local key = if shot.Thrown then `{shot.Thrown}/{shot.Tier}` else shot.Model
	if not key then return nil end
	if pools[key] then return pools[key] end

	local template = if shot.Thrown then thrownTemplate(shot.Thrown, shot.Tier) else Pool.Template(shot.Model)
	if not template then return nil end

	local pool = PartCache.new(template, Config.PoolSize, Pool.Folder())
	pool.ExpansionSize = Config.PoolSize
	pools[key] = pool

	return pool
end

function Pool.GiveBack(pool, part: BasePart)
	if part.Parent then
		pool:ReturnPart(part)
		return
	end

	local index = table.find(pool.InUse, part)

	if index then
		table.remove(pool.InUse, index)
	end
end

function Pool.Take(pool): BasePart
	local part = pool:GetPart()

	while not part.Parent do
		Pool.GiveBack(pool, part)
		part = pool:GetPart()
	end

	return part
end

return Pool
