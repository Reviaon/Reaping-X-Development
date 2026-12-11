local AttackService = {}

local Settings = {
	TrackFade = 0.15, --@ Crossfade when one track replaces another, seconds
	HitEffectPath = "Combat.Hit", --@ ClientEffects path for the impact effect
	HitEffectMethod = "Emit",
	HitRetractMethod = "Retract",
	RelayKey = "VisualRelay", --@ Controller key holding the EffectService relay
	CombatRelayKey = "CombatRelay", --@ Controller key holding the CombatService relay
	LivingPath = { "World", "Live" }, --@ Workspace folder holding characters a hitbox may catch
}

AttackService.Settings = Settings

local _scopes = setmetatable({}, { __mode = "k" })

local _localEffects = nil

local function localEffects()
	if _localEffects then return _localEffects end
	if not game:GetService("RunService"):IsClient() then return nil end

	local first = game:GetService("ReplicatedFirst")
	local modules = first:FindFirstChild("Modules")
	local module = modules and modules:FindFirstChild("ClientEffects")

	if not module then return nil end

	local ok, handler = pcall(require, module)
	if not ok then return nil end

	_localEffects = handler
	return _localEffects
end

local function part(key, name)
	return key .. "/" .. name
end

function AttackService:Scope(controller)
	local scope = _scopes[controller]

	if not scope then
		scope = { threads = {}, tracks = {}, hitboxes = {}, holds = {}, easing = {} }
		_scopes[controller] = scope
	end

	return scope
end

function AttackService:Cancel(controller, key)
	local scope = self:Scope(controller)
	local thread = scope.threads[key]

	if thread then
		task.cancel(thread)
		scope.threads[key] = nil
	end
end

function AttackService:Schedule(controller, key, delay_for, callback)
	self:Cancel(controller, key)

	local scope = self:Scope(controller)

	scope.threads[key] = task.delay(delay_for, function()
		scope.threads[key] = nil
		callback()
	end)

	return scope.threads[key]
end

function AttackService:GetTrack(controller, key)
	return self:Scope(controller).tracks[key]
end

function AttackService:StopTrack(controller, key, fade)
	local scope = self:Scope(controller)
	local track = scope.tracks[key]

	if track then
		track:Stop(fade or Settings.TrackFade)
		scope.tracks[key] = nil
	end
end

function AttackService:SwapTrack(controller, key, character, animationName, properties)
	self:StopTrack(controller, key)

	if not character then return nil end

	local track = controller.AnimatorService:PlayTrack(character, animationName, properties)
	self:Scope(controller).tracks[key] = track

	return track
end

function AttackService:Broadcast(controller, payload)
	local relay = controller[Settings.RelayKey]
	if not relay then return false end

	relay.CreateVisual:Fire("SpawnVisual", payload)
	return true
end

function AttackService:PlayLocal(payload)
	local effects = localEffects()
	if not effects then return false end

	effects:Fire(payload)
	return true
end

--@ reaction names the one hit reaction the victim plays; nil leaves it to the victim's random set.
function AttackService:HitPayload(character, victim, effect, weaponId, comboIndex, reaction)
	return {
		Effect = Settings.HitEffectPath,
		Method = Settings.HitEffectMethod,
		Info = {
			Target = victim,
			Attacker = character,
			Effect = effect,
			WeaponId = weaponId,
			ComboIndex = comboIndex,
			Reaction = reaction,
		},
	}
end

--@ Drawn by the attacker ahead of the server, so it is marked: a guard the server saw and this
--@ client hadn't yet gets it retracted (RetractPayload).
function AttackService:PlayHit(character, victim, effect, weaponId, comboIndex, reaction)
	local payload = self:HitPayload(character, victim, effect, weaponId, comboIndex, reaction)
	payload.Info.Predicted = true

	return self:PlayLocal(payload)
end

function AttackService:RetractPayload(victim)
	return {
		Effect = Settings.HitEffectPath,
		Method = Settings.HitRetractMethod,
		Info = { Target = victim },
	}
end

--@ Plays on this client now and relays to every other client.
function AttackService:BroadcastVisual(controller, payload)
	payload.SkipSender = true

	self:PlayLocal(payload)
	return self:Broadcast(controller, payload)
end

function AttackService:ReportHit(controller, victim, weaponId, comboIndex)
	local relay = controller[Settings.CombatRelayKey]
	if not relay then return false end

	local character = controller.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local attackerRoot = root and controller.PositionService.Pack(root.CFrame) or nil

	relay.ReportHit:Fire(victim, weaponId, comboIndex, attackerRoot)
	return true
end

function AttackService:LivingFolder()
	local found = workspace

	for _, segment in Settings.LivingPath do
		found = found:FindFirstChild(segment)
		if not found then return nil end
	end

	return found
end

--@ Freezes a swing's track for duration seconds, then resumes it at its speed. The swing's ease-out
--@ waits the same time, so the frozen frames are added to the swing rather than cut from its end.
function AttackService:Freeze(controller, key, duration: number): boolean
	local scope = self:Scope(controller)
	local track = scope.tracks[key]

	if duration <= 0 or not track or not track.IsPlaying or track.Speed == 0 then return false end
	if scope.easing[key] == track then return false end

	local speed = track.Speed

	scope.holds[key] = (scope.holds[key] or 0) + duration
	track:AdjustSpeed(0)

	task.delay(duration, function()
		if scope.tracks[key] == track and scope.easing[key] ~= track and track.IsPlaying and track.Speed == 0 then
			track:AdjustSpeed(speed)
		end
	end)

	return true
end

function AttackService:ScheduleEaseOut(controller, key, track, timing)
	local scope = self:Scope(controller)
	local swing = key

	scope.holds[swing] = 0
	scope.easing[swing] = nil

	key = part(key, "ease")
	self:Cancel(controller, key)

	if not track then return end

	local ease_out = math.min(timing.ease_out, timing.duration)
	if ease_out <= 0 then return end

	local RunService = game:GetService("RunService")
	local speed = timing.speed
	local start_at = math.max(timing.duration - ease_out, 0)

	self:Schedule(controller, key, start_at, function()
		local held = 0

		while (scope.holds[swing] or 0) > held do
			local owed = scope.holds[swing] - held
			held += owed
			task.wait(owed)
		end

		if not (track and track.IsPlaying) then return end

		scope.easing[swing] = track

		local began = os.clock()

		while track.IsPlaying do
			local alpha = math.clamp((os.clock() - began) / ease_out, 0, 1)
			track:AdjustSpeed(speed * (1 - alpha))

			if alpha >= 1 then break end

			RunService.Heartbeat:Wait()
		end

		if not track.IsPlaying then return end

		track:AdjustSpeed(0)

		if timing.ease_pause > 0 then
			task.wait(timing.ease_pause)
		end

		if track.IsPlaying then
			track:Stop(timing.ease_fade)
		end
	end)
end

function AttackService:ReportLunge(controller, weaponId, comboIndex, direction)
	local relay = controller[Settings.CombatRelayKey]
	if not relay then return false end

	relay.ReportLunge:Fire(weaponId, comboIndex, { direction.X, direction.Y, direction.Z })
	return true
end

function AttackService:ReportSwing(controller, weaponId, comboIndex)
	local relay = controller[Settings.CombatRelayKey]
	if not relay then return false end

	relay.ReportSwing:Fire(weaponId, comboIndex)
	return true
end

function AttackService:ReportDive(controller)
	local relay = controller[Settings.CombatRelayKey]
	if not relay then return false end

	relay.ReportDive:Fire()
	return true
end

function AttackService:ScheduleImpulse(controller, key, character, timing, options)
	key = part(key, "impulse")
	self:Cancel(controller, key)

	local impulse = timing.impulse
	if not impulse then return end

	options = options or {}

	self:Schedule(controller, key, timing.impulse_delay, function()
		if not character or not character.Parent then return end

		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then return end

		local direction = root.CFrame.LookVector

		local recipe = controller.KnockbackService.Lunge(character, direction, {
			speed = impulse.speed,
			duration = impulse.duration,
			falloff = impulse.falloff,
			rampIn = impulse.rampIn,
			distance = impulse.distance,
			influence = impulse.influence,
			priority = timing.impulse_priority,
		})

		if recipe and options.onLunge then
			options.onLunge(recipe, direction)
		end
	end)
end

function AttackService:CancelHitbox(controller, key)
	key = part(key, "hitbox")
	self:Cancel(controller, key)

	local scope = self:Scope(controller)
	local handle = scope.hitboxes[key]

	if handle then
		if not handle.Disposed then
			handle:Dispose()
		end
		scope.hitboxes[key] = nil
	end
end

--@ target's pair-scene partner stands nearer the attacker and can be hit, so it takes the swing instead
local function shielded(controller, attacker: Model, target: Model): boolean
	local scenes = controller.PairSceneService
	local partner = scenes and scenes.PartnerOf(target)

	if not partner or partner == attacker or controller.StatusService:IsMeleeImmune(partner) then return false end

	local from = attacker:FindFirstChild("HumanoidRootPart")
	local mine = target:FindFirstChild("HumanoidRootPart")
	local theirs = partner:FindFirstChild("HumanoidRootPart")

	if not from or not mine or not theirs then return false end

	return (theirs.Position - from.Position).Magnitude < (mine.Position - from.Position).Magnitude
end

function AttackService:ScheduleHitbox(controller, key, character, timing, options)
	self:CancelHitbox(controller, key)

	key = part(key, "hitbox")
	options = options or {}

	local hitbox = timing.hitbox
	if not hitbox or hitbox.enabled == false then return end

	local living = self:LivingFolder()
	if not living then
		warn("[AttackService] workspace.World.Live is missing, so no hitbox was spawned.")
		return
	end

	self:Schedule(controller, key, timing.hitbox_delay, function()
		if not character or not character.Parent then return end
		if controller.StatusService:IsHitYielded(character) then return end

		local data = controller.CombatConfig:BuildHitboxData(hitbox)
		data.Attacker = character
		data.Debug = controller.DebugService.IsEnabled()

		local handle = controller.HitboxService.New(hitbox.shape, data, { living }, { character })

		self:Scope(controller).hitboxes[key] = handle
		controller:Set("_activeHitbox", handle)

		local hits = {}

		handle.onHit:Connect(function(target)
			if controller.StatusService:IsHitYielded(character) then return end
			if controller.StatusService:IsMeleeImmune(target) then return end
			if shielded(controller, character, target) then return end

			controller:Set("_lastHitTarget", target)
			table.insert(hits, target)

			local root = character:FindFirstChild("HumanoidRootPart")

			local guarded = root and controller.StatusService:IsGuardingFrom(target, root.Position)
			local predicted = not options.predict or options.predict(target)

			if not guarded and predicted then
				self:PlayHit(character, target, hitbox.effect, options.weaponId, timing.combo_index, options.reaction)
			end

			if options.report then
				options.report(target)
			else
				self:ReportHit(controller, target, options.weaponId, timing.combo_index)
			end

			if options.onHit then
				options.onHit(target, not guarded and predicted)
			end
		end)

		task.delay(hitbox.duration, function()
			if handle and not handle.Disposed then
				handle:Dispose()
			end

			local scope = self:Scope(controller)
			if scope.hitboxes[key] == handle then
				scope.hitboxes[key] = nil
			end

			if handle._data and handle._data.Debug then
				local label = string.format("[Hitbox] %s combo %d", tostring(options.weaponId), timing.combo_index)

				if #hits == 0 then
					warn(label .. " -> no targets")
				else
					local names = {}
					for _, target in hits do
						table.insert(names, target.Name)
					end
					warn(string.format("%s -> %d: %s", label, #hits, table.concat(names, ", ")))
				end
			end
		end)
	end)
end

function AttackService:CancelSwing(controller, key, fade)
	self:Cancel(controller, part(key, "ease"))
	self:Cancel(controller, part(key, "impulse"))
	self:CancelHitbox(controller, key)
	self:StopTrack(controller, key, fade)
end

function AttackService:HitboxSpent(controller, key): boolean
	key = part(key, "hitbox")
	local scope = self:Scope(controller)

	return scope.threads[key] == nil and scope.hitboxes[key] == nil
end

--@ Cancels every swing whose hitbox is spent; true if one is still before or inside its hitbox.
function AttackService:ReleaseSpentSwings(controller, fade): boolean
	local holding = false

	for key in self:Scope(controller).tracks do
		if self:HitboxSpent(controller, key) then
			self:CancelSwing(controller, key, fade)
		else
			holding = true
		end
	end

	return holding
end

return AttackService
