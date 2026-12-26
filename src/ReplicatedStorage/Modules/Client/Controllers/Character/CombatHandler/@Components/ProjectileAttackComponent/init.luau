--[[@
	**Projectile attack**: everything players launch, from drawing the bow to throwing a weapon
	- **Styles** (`Styles/<Style>`) own the controls and what happens after a launch; the weapon's settings pick one (`CombatConfig:ResolveRanged`)
	- **Shared by every style:** the phases and their clips (`Cycle`), aiming (`Aim`, `Line`), arms that shake at full draw (`Shake`), leaning out (`Peek`), the shot itself (`Shot`), its sounds (`Sounds`), and other players' aiming (`Observe`)
	- **Buttons** all come through `Press`, `Release`, `Reload` and `Poll`
	  - `Press` returns whether this component used the click; if not, it does what it normally does
	  - `Release` returns whether that was only a tap, which the button's normal action should have
]]
local RunService = game:GetService("RunService")

local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")

local Config = require("@self/Config")
local Types = require("@self/Types")
local Weapon = require("@self/Weapon")
local Cycle = require("@self/Shooting/Cycle")
local Aim = require("@self/Aiming/Aim")
local Shake = require("@self/Aiming/Shake")
local Peek = require("@self/Aiming/Peek")
local Stance = require("@self/Pose/Stance")
local Hand = require("@self/Arrow/Hand")
local Ember = require("@self/Arrow/Ember")
local Nock = require("@self/Arrow/Nock")
local Quiver = require("@self/Arrow/Quiver")
local Shot = require("@self/Shooting/Shot")
local Observe = require("@self/Shooting/Observe")
local Line = require("@self/Aiming/Line")
local Cursor = require("@self/Aiming/Cursor")

local ProjectileAttackComponent = {}

local styles: { [string]: Types.Style } = {}

for _, module in script:WaitForChild("Styles"):GetChildren() do
	if module:IsA("ModuleScript") then
		styles[module.Name] = require(module) :: any
	end
end

local function stateOf(controller)
	local state = controller:Scope(Config.Scope)

	if state.phase == nil then
		state.phase = "Idle"
		state.nocked = true
		state.held = false
		state.queued = false
		state.tracks = {}
		state.clips = {}
	end

	return state
end

local function heldStyle(controller): Types.Style?
	local _, _, name = Weapon.Of(controller)
	return if name then styles[name] else nil
end

local function step(controller, dt: number)
	local state = stateOf(controller)
	local _, projectile = Weapon.Current(controller, state)

	if state.phase ~= "Idle" then
		if not projectile or Weapon.Cancelled(controller) then
			ProjectileAttackComponent:Deactivate(controller)
			return
		end

		state.style.Step(controller, state)

		if state.phase ~= "Idle" then
			Cycle.Advance(controller, state, projectile)
		end
	end

	if state.phase == "Idle" and os.clock() - (state.settledAt or 0) > Config.NockSettle then
		state.nocked = AmmoService.Nocked(controller.Character)
	end

	if projectile and controller.Character then
		Nock.Update(controller.Character, state, projectile)
		Quiver.Update(controller.Character, state)
		Ember.Dip(controller.Character, state, projectile, dt)
	else
		Ember.Drop(state)
		Quiver.Return(state)
	end

	Hand.Update(state)
	Aim.HoldEquipped(if controller.Character then select(2, Weapon.Of(controller)) else nil)
	Observe.Step(controller, dt)
end

local function aimStep(controller, state, dt: number)
	local Character = controller.Character

	if not Character then
		Cursor.Update(controller, state)
		return
	end

	local _, projectile = Weapon.Current(controller, state)
	local active = state.phase ~= "Idle" and projectile ~= nil

	local muzzle, axis = nil, nil

	local aiming = active and (state.phase ~= "Reloading" or state.held)

	Peek.Step(controller, if aiming then projectile else nil, dt)

	if active then
		local stance = Stance.Of(controller, projectile)

		Shake.Step(state, projectile, stance, dt)
		muzzle, axis = Shot.Muzzle(controller, state, projectile)

		if axis and (not state.shown or state.phase == "Reloading") then
			muzzle, axis = nil, nil
		end

		Aim.Face(controller, state, projectile, dt, muzzle, axis, if stance then stance.status else nil)
	else
		state.shake, state.shaken = nil, 0
	end

	local settings = projectile and projectile.arm_pitch or state.armSettings

	if settings and (active or Aim.ArmsMoved(state)) then
		local target = if active then Aim.ArrowPitch(Character, state, state.aimPoint, muzzle, axis) else 0

		Aim.PitchArms(Character, state, settings, target, dt, state.shake)
		Aim.SendPitch(controller, state)
	end

	if active then
		Line.Update(controller, state, projectile)
	else
		Line.Hide(state)
	end

	Cursor.Update(controller, state)
end

function ProjectileAttackComponent:ObserveShot(controller, ...)
	Shot.Observe(controller, ...)
end

function ProjectileAttackComponent:Press(controller, button: Types.Button, begin: Types.Begin): boolean
	local state = stateOf(controller)
	local style = state.style or heldStyle(controller)

	return style ~= nil and style.Press(controller, state, button, begin)
end

function ProjectileAttackComponent:Release(controller, button: Types.Button): boolean
	local state = stateOf(controller)
	local tapped = false

	for _, style in styles do
		if style.Release(controller, state, button) then
			tapped = true
		end
	end

	return tapped
end

--@ Whether the weapon in hand is one that reloads, and so the key was for it
function ProjectileAttackComponent:Reload(controller, begin: Types.Begin): boolean
	local state = stateOf(controller)
	local style = state.style or heldStyle(controller)
	if not style or not style.Reload then return false end

	style.Reload(controller, state, begin)

	return true
end

function ProjectileAttackComponent:Poll(controller, begin: Types.Begin)
	local style = heldStyle(controller)

	if style and style.Poll then
		style.Poll(controller, stateOf(controller), begin)
	end
end

function ProjectileAttackComponent:Thrown(controller): boolean
	return stateOf(controller).kept ~= nil
end

function ProjectileAttackComponent:CanActivate(controller, _combatState): boolean
	local state = stateOf(controller)
	local style = heldStyle(controller)

	if not controller.Character or not style or state.phase ~= "Idle" then return false end
	if not style.Ready(controller, state) then return false end

	return not Weapon.Cancelled(controller)
end

function ProjectileAttackComponent:Activate(controller, combatState)
	local state = stateOf(controller)
	local style = heldStyle(controller)
	if not style or state.phase ~= "Idle" then return end

	state.style = style
	state.combat = combatState
	state.savedAutoRotate = controller.Humanoid and controller.Humanoid.AutoRotate

	controller.StatusService:SetStatus(controller.Character, Config.Status, true)
	Cycle.Enter(controller, state, style.Start(state))
end

function ProjectileAttackComponent:Deactivate(controller, _combatState)
	Cycle.Cancel(controller, stateOf(controller))
end

function ProjectileAttackComponent:Init(controller)
	ProjectileAttackComponent.Reset(controller)

	if not controller.Character then return end

	local state = stateOf(controller)
	state.trove = controller.Trove.new()

	state.trove:Add(RunService.RenderStepped:Connect(function(dt)
		step(controller, dt)
	end))

	RunService:BindToRenderStep(Config.Facing.Step, Config.Facing.Priority, function(dt)
		aimStep(controller, state, dt)
	end)
end

function ProjectileAttackComponent.Reset(controller)
	if not controller then return end

	local state = stateOf(controller)

	Cycle.Unwatch(state)
	Cycle.StopTracks(state, 0)
	RunService:UnbindFromRenderStep(Config.Facing.Step)

	if state.trove then
		state.trove:Clean()
		state.trove = nil
	end

	Nock.Reset(state)
	Quiver.Return(state)
	Hand.Reset(state)
	Line.Destroy(state)
	Cursor.Reset()
	Aim.RestoreArms(state)
	Peek.Reset(controller)
	Aim.HoldFov(nil, false)
	Aim.HoldLock(nil, false)
	Aim.HoldEquipped(nil)

	state.phase = "Idle"
	state.style = nil
	state.kept = nil
	state.settledAt = nil
	state.shake = nil
	state.shaken = 0
	state.nocked = true
	state.held = false
	state.blocked = false
	state.queued = false
	state.reload = false
	state.wanted = nil
	state.fresh = false
	state.combat = nil
end

return ProjectileAttackComponent
