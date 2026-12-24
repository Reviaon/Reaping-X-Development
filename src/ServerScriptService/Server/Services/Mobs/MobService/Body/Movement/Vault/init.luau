local Arc = require("./Arc")
local Clip = require("@self/Clip")
local Config = require("@self/Config")
local Scan = require("@self/Scan")
local Solve = require("@self/Solve")

local Vault = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function heading(mob): Vector3?
	if mob.Halted or mob.Arc or not mob.Moving or mob.Nudging or not mob.Destination then return nil end
	if mob.Stopping and not mob.Coasting then return nil end

	local offset = flat(mob.Destination - mob.Root.Position)

	return if offset.Magnitude > 1e-3 then offset.Unit else nil
end

local function finish(mob, record)
	mob.Vaulting = nil

	if mob.Arc and mob.Arc ~= record.Arc then return end

	Clip.Stop(mob, record.Vault)

	if mob.Arc then
		Arc.Stop(mob)
	end

	if mob:IsDisabled() then
		mob:Halt()
		return
	end

	if not record.Landed or not mob.Root then return end

	mob.Speed = record.Speed

	if not mob.Moving then
		mob.Moving = true
		mob.Stopping = record.Stopping
		mob.Destination = record.Destination
		mob.DesiredSpeed = record.DesiredSpeed
		mob.Overrun = record.Overrun
		mob.Settle = record.Settle
		mob.Coasting = record.Coasting

		if record.Surging then
			record.Surging.At += os.clock() - record.At
			mob.Surging = record.Surging
		end
	end

	mob.Humanoid:MoveTo(mob.Destination)
end

local function begin(mob, vault, plan)
	local height, airtime = Solve.Arc(plan, mob.Body, vault, math.max(mob.Speed, mob:Setting(vault.launch)))
	local record = {
		Vault = vault,
		Destination = mob.Destination,
		DesiredSpeed = mob.DesiredSpeed,
		Speed = mob.Speed,
		Stopping = mob.Stopping,
		Surging = mob.Surging,
		Overrun = mob.Overrun,
		Settle = mob.Settle,
		Coasting = mob.Coasting,
		At = os.clock(),
		Landed = false,
	}

	Arc.Begin(mob, plan.Landing, airtime, height, {
		Hold = true,
		OnLand = function()
			record.Landed = true
		end,
	})

	record.Arc = mob.Arc
	mob.Vaulting = record
	mob.VaultedAt = os.clock()
	Clip.Play(mob, vault, airtime)
end

function Vault.Plan(mob, direction: Vector3, reach: number): Scan.Plan?
	local vault = mob.Config.vault
	if not vault or not mob.Root or mob.DesiredSpeed < vault.min_speed then return nil end

	return Scan.Ahead(mob, direction, reach, vault)
end

function Vault.Step(mob)
	local record = mob.Vaulting

	if record then
		if mob.Arc ~= record.Arc or record.Landed or mob:IsDisabled() then
			finish(mob, record)
		end

		return
	end

	local vault = mob.Config.vault
	if not vault then return end

	local now = os.clock()
	if now < (mob.VaultScanAt or 0) then return end

	mob.VaultScanAt = now + Config.Interval

	if mob.VaultedAt and now - mob.VaultedAt < vault.cooldown then return end
	if mob.Speed < vault.min_speed or mob.Humanoid.FloorMaterial == Enum.Material.Air then return end

	local direction = heading(mob)
	if not direction then return end

	local body = mob.Body
	local nose = body.HalfLength + body.Radius
	local reach = nose + mob.Speed * vault.look
	local remaining = flat(mob.Destination - mob.Root.Position).Magnitude
	local plan = Scan.Ahead(mob, direction, math.min(reach, remaining + nose), vault)
	if not plan then return end

	if plan.Face > nose + vault.takeoff then
		mob.VaultScanAt = now
		return
	end

	begin(mob, vault, plan)
end

function Vault.Describe(mob): { string }
	local vault = mob.Config.vault
	if not vault then return { "no vault config" } end

	local height, step = Scan.Limits(mob, vault)
	local lines = { string.format("hops %.1f-%.1f studs", step, height) }

	if mob.Vaulting then
		table.insert(lines, string.format("vaulting, %.2fs left", Arc.Remaining(mob)))
	elseif mob.VaultedAt then
		table.insert(lines, string.format("last hop %.1fs ago", os.clock() - mob.VaultedAt))
	end

	return lines
end

return Vault
