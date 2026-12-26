local Defaults = require("./Defaults")
local Schema = {}

Schema.Weapon = {
	Rig = "string",
	RigAttachments = "table",
	MaxCombo = "number",
	base_damage = "number|table",
	attack_speed = "number|table",
	attack_cooldown = "number|table",
	attack_cooldown_final = "number|table",
	attack_duration = "number|table",
	ease_out = "number|table",
	ease_pause = "number|table",
	ease_fade = "number|table",
	hit_stop = "number|table",
	light_impulse = "table",
	hitbox = "table",
	knockback = "table",
	finisher = "table|boolean",
	hitstun = "number|table",
	idle_while_moving = "boolean",
	idle_priority = "string",
	projectile = "table",
	throw = "table",
	flame = "table",
	plain = "boolean",
	fists = "boolean",
}

Schema.Flame = {
	seconds = "number",
	wick = "string",
}

Schema.Projectile = {
	animations = "table",
	starts = "table",
	speeds = "table",
	sounds = "table",
	nock = "table",
	release_at = "number",
	model = "string",
	quiver = "string",
	look = "string",
	drag = "number",
	speed = "number",
	gravity = "number",
	max_range = "number",
	fire_interval = "number",
	tiers = "table",
	face_rate = "number",
	markers = "table",
	aim_fov = "number",
	drop_aim = "boolean",
	drop_marks = "table",
	aim_lock = "boolean",
	equip_lock = "boolean",
	pause_idle = "boolean",
	release_shake = "string",
	sever_carry = "number",
	unblockable = "boolean",
	arm_pitch = "table",
	aim_line = "string",
	hold_shake = "number",
	lean = "boolean",
	stick_depth = "number",
	hit_radius = "number",
	impale = "table",
	stances = "table",
	flammable = "boolean",
}

Schema.Throw = table.clone(Schema.Projectile)
Schema.Throw.nock = nil
Schema.Throw.model = nil
Schema.Throw.quiver = nil
Schema.Throw.from = "Vector3"
Schema.Throw.damage = "number"
Schema.Throw.rebounds = "boolean"
Schema.Throw.lodge_time = "number"

Schema.ProjectileArmPitch = {
	joints = "table",
	max = "number",
	rate = "number",
	axis = "string",
}

Schema.ProjectileTier = {
	draw = "number",
	speed = "number",
	gravity = "number",
}

Schema.ProjectileMarkers = {
	release = "string",
	nock = "string",
}

Schema.ProjectileAnimations = {
	draw = "string",
	hold = "string",
	fire = "string",
	reload = "string",
}

Schema.ProjectileStance = {
	status = "string",
	animations = "table",
	moving = "table",
	under = "table",
	speeds = "table",
	aim_line = "string",
	hold_shake = "number",
	flight = "table",
}

Schema.ProjectileFlight = {
	speed = "number",
	gravity = "number",
	drag = "number",
}

Schema.ProjectileMoving = {
	draw = "string|table",
	hold = "string|table",
	fire = "string|table",
	reload = "string|table",
}

Schema.ProjectileDirections = {
	Forward = "string",
	Backward = "string",
	Left = "string",
	Right = "string",
}

Schema.ProjectileStarts = {
	draw = "number",
	hold = "number",
	fire = "number",
	reload = "number",
}

Schema.ProjectileSounds = {
	draw = "string",
	reload = "string",
	quick = "string",
	charged = "string",
	release = "string",
}

Schema.ProjectileNock = {
	part = "string",
	idle = "string",
	aim = "string",
	reload = "string",
	reappear_at = "number",
}

Schema.Finisher = {
	enabled = "boolean",
	ragdoll = "number",
	recovery = "number",
	speed = "number",
	lift = "number",
	spin = "number",
	gravity = "number",
}

Schema.ImpulseEntry = {
	speed = "number",
	duration = "number",
	falloff = "number",
	priority = "number",
	influence = "number",
}

Schema.Impulse = table.clone(Schema.ImpulseEntry)
Schema.Impulse.impulse = "table"
Schema.Impulse.impulse_delay = "number|table"

Schema.KnockbackEntry = {
	speed = "number",
	duration = "number",
	falloff = "number",
	priority = "number",
	enabled = "boolean",
}

Schema.Knockback = table.clone(Schema.KnockbackEntry)
Schema.Knockback.knockback = "table"

Schema.HitboxEntry = {
	shape = "string",
	size = "Vector3",
	offset = "Vector3",
	duration = "number",
	hitbox_delay = "number",
	max_targets = "number",
	max_hits_per_target = "number",
	effect = "string",
	enabled = "boolean",
}

Schema.Hitbox = table.clone(Schema.HitboxEntry)
Schema.Hitbox.hitbox = "table"
Schema.Hitbox.hitbox_delay = "number|table"

local function typeMatches(value, spec: string): boolean
	for expected in string.gmatch(spec, "[^|]+") do
		if typeof(value) == expected then
			return true
		end
	end

	return false
end

local function distance(a: string, b: string): number
	local rows = {}

	for i = 0, #a do
		rows[i] = { [0] = i }
	end

	for j = 0, #b do
		rows[0][j] = j
	end

	for i = 1, #a do
		for j = 1, #b do
			local cost = string.sub(a, i, i) == string.sub(b, j, j) and 0 or 1
			local value = math.min(rows[i - 1][j] + 1, rows[i][j - 1] + 1, rows[i - 1][j - 1] + cost)

			if
				i > 1 and j > 1
				and string.sub(a, i, i) == string.sub(b, j - 1, j - 1)
				and string.sub(a, i - 1, i - 1) == string.sub(b, j, j)
			then
				value = math.min(value, rows[i - 2][j - 2] + 1)
			end

			rows[i][j] = value
		end
	end

	return rows[#a][#b]
end

local function nearestKey(key: string, schema): string?
	local best, bestScore = nil, math.huge
	local lowered = string.lower(key)

	for known in schema do
		local score = distance(lowered, string.lower(known))

		if score < bestScore then
			best, bestScore = known, score
		end
	end

	if best and bestScore <= math.max(2, math.floor(#key / 3)) then
		return best
	end

	return nil
end

local function validateShape(weapon: string, label: string, tbl, schema)
	for key, value in tbl do
		if typeof(key) ~= "string" then continue end

		local spec = schema[key]

		if spec == nil then
			local suggestion = nearestKey(key, schema)
			warn(`[CombatConfig] {weapon}.{label}{key} is not a known key{suggestion and `, did you mean "{suggestion}"?` or "."}`)
		elseif not typeMatches(value, spec) then
			warn(`[CombatConfig] {weapon}.{label}{key} should be {spec}, got {typeof(value)}.`)
		end
	end
end

local function validateLength(weapon: string, label: string, value, maxCombo: number)
	if typeof(value) ~= "table" or typeof(maxCombo) ~= "number" then return end
	if next(value) == nil or #value == 0 then return end

	if #value < maxCombo then
		warn(`[CombatConfig] {weapon}.{label} has {#value} entries but MaxCombo is {maxCombo}; the rest fall back to defaults.`)
	end
end

local function validateEntries(weapon: string, label: string, entries, schema)
	if typeof(entries) ~= "table" then return end

	for combo, entry in entries do
		if typeof(entry) == "table" then
			validateShape(weapon, `{label}[{combo}].`, entry, schema)
		end
	end
end

local function validateStance(weapon: string, label: string, stance)
	validateShape(weapon, label, stance, Schema.ProjectileStance)

	if typeof(stance.status) ~= "string" then
		warn(`[CombatConfig] {weapon}.{label}status is missing, so the stance never applies.`)
	end

	if typeof(stance.animations) == "table" then
		validateShape(weapon, `{label}animations.`, stance.animations, Schema.ProjectileAnimations)
	end

	if typeof(stance.speeds) == "table" then
		validateShape(weapon, `{label}speeds.`, stance.speeds, Schema.ProjectileStarts)
	end

	if typeof(stance.flight) == "table" then
		validateShape(weapon, `{label}flight.`, stance.flight, Schema.ProjectileFlight)
	end

	if typeof(stance.moving) == "table" then
		validateShape(weapon, `{label}moving.`, stance.moving, Schema.ProjectileMoving)

		for key, set in stance.moving do
			if typeof(set) == "table" then
				validateShape(weapon, `{label}moving.{key}.`, set, Schema.ProjectileDirections)
			end
		end
	end

	if typeof(stance.under) == "table" then
		for _, key in stance.under do
			if Schema.ProjectileAnimations[key] == nil or key == "hold" then
				warn(`[CombatConfig] {weapon}.{label}under lists "{key}", which is not draw, fire or reload.`)
			end
		end
	end
end

local function validateRanged(weapon: string, label: string, ranged, schema)
	validateShape(weapon, label, ranged, schema)

	if typeof(ranged.animations) == "table" then
		validateShape(weapon, `{label}animations.`, ranged.animations, Schema.ProjectileAnimations)
	end

	if typeof(ranged.starts) == "table" then
		validateShape(weapon, `{label}starts.`, ranged.starts, Schema.ProjectileStarts)
	end

	if typeof(ranged.speeds) == "table" then
		validateShape(weapon, `{label}speeds.`, ranged.speeds, Schema.ProjectileStarts)
	end

	local sounds = ranged.sounds
	if typeof(sounds) == "table" then
		validateShape(weapon, `{label}sounds.`, sounds, Schema.ProjectileSounds)
	end

	if typeof(ranged.nock) == "table" then
		validateShape(weapon, `{label}nock.`, ranged.nock, Schema.ProjectileNock)
	end

	if typeof(ranged.arm_pitch) == "table" then
		validateShape(weapon, `{label}arm_pitch.`, ranged.arm_pitch, Schema.ProjectileArmPitch)
	end

	if typeof(ranged.tiers) == "table" then
		for tier, entry in ranged.tiers do
			if typeof(entry) == "table" then
				validateShape(weapon, `{label}tiers.{tier}.`, entry, Schema.ProjectileTier)
			end
		end
	end

	if typeof(ranged.markers) == "table" then
		validateShape(weapon, `{label}markers.`, ranged.markers, Schema.ProjectileMarkers)
	end

	if typeof(ranged.stances) == "table" then
		for index, stance in ranged.stances do
			if typeof(stance) == "table" then
				validateStance(weapon, `{label}stances[{index}].`, stance)
			end
		end
	end
end

function Schema.Validate(weapon: string, data)
	if typeof(data) ~= "table" then
		warn(`[CombatConfig] Weapon module "{weapon}" did not return a table.`)
		return
	end

	validateShape(weapon, "", data, Schema.Weapon)

	local maxCombo = typeof(data.MaxCombo) == "number" and data.MaxCombo or nil
	if maxCombo then
		validateLength(weapon, "attack_duration", data.attack_duration, maxCombo)
	end

	local impulse = data.light_impulse
	if typeof(impulse) == "table" then
		validateShape(weapon, "light_impulse.", impulse, Schema.Impulse)

		if maxCombo then
			validateLength(weapon, "light_impulse.impulse_delay", impulse.impulse_delay, maxCombo)
			validateLength(weapon, "light_impulse.impulse", impulse.impulse, maxCombo)
		end

		validateEntries(weapon, "light_impulse.impulse", impulse.impulse, Schema.ImpulseEntry)
	end

	local knockback = data.knockback
	if typeof(knockback) == "table" then
		validateShape(weapon, "knockback.", knockback, Schema.Knockback)
		validateEntries(weapon, "knockback.knockback", knockback.knockback, Schema.KnockbackEntry)
	end

	if typeof(data.finisher) == "table" then
		validateShape(weapon, "finisher.", data.finisher, Schema.Finisher)
	end

	if typeof(data.idle_priority) == "string" and not pcall(function() return Enum.AnimationPriority[data.idle_priority] end) then
		warn(`[CombatConfig] {weapon}.idle_priority "{data.idle_priority}" is not an AnimationPriority.`)
	end

	if typeof(data.flame) == "table" then
		validateShape(weapon, "flame.", data.flame, Schema.Flame)
	end

	if typeof(data.projectile) == "table" then
		validateRanged(weapon, "projectile.", data.projectile, Schema.Projectile)
	end

	if typeof(data.throw) == "table" then
		validateRanged(weapon, "throw.", data.throw, Schema.Throw)
	end

	if typeof(data.projectile) == "table" and typeof(data.throw) == "table" then
		warn(`[CombatConfig] {weapon} has both projectile and throw, but a weapon is launched one way.`)
	end

	local hitbox = data.hitbox
	if typeof(hitbox) == "table" then
		validateShape(weapon, "hitbox.", hitbox, Schema.Hitbox)

		if typeof(hitbox.shape) == "string" and not Defaults.HitboxShapes[hitbox.shape] then
			warn(`[CombatConfig] {weapon}.hitbox.shape "{hitbox.shape}" is not Box, Sphere or Cylinder.`)
		end

		if typeof(hitbox.hitbox) == "table" then
			for combo, entry in hitbox.hitbox do
				if typeof(entry) ~= "table" then continue end

				validateShape(weapon, `hitbox.hitbox[{combo}].`, entry, Schema.HitboxEntry)

				if typeof(entry.shape) == "string" and not Defaults.HitboxShapes[entry.shape] then
					warn(`[CombatConfig] {weapon}.hitbox.hitbox[{combo}].shape "{entry.shape}" is not Box, Sphere or Cylinder.`)
				end

				if maxCombo and typeof(combo) == "number" and combo > maxCombo then
					warn(`[CombatConfig] {weapon}.hitbox.hitbox[{combo}] is past MaxCombo {maxCombo}, so it never runs.`)
				end
			end
		end
	end
end

return Schema
