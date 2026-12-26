--[[@
	**LeanComponent**: the body leans into its run, back from a stop and into a turn, and turns to a diagonal
	- **`Body`** measures how one body really moves and springs its root joint after it, on top of whatever clip plays
	- **Own body:** upright under `UprightStatuses` and through impulses; the diagonal turn comes from `StrafeComponent`
	- **`Peek`** adds the lean out to one side while aiming the bow
	- **`Others`** does the same for players near the camera. The root joint isn't replicated, so before this nobody saw anyone else lean
]]
local Body = require("@self/Body")
local Config = require("@self/Config")
local Others = require("@self/Others")
local Types = require("@self/Types")

local LeanComponent = {}

local SCOPE = "Lean"

local function heldUpright(controller, body: Types.Body): boolean
	local humanoid = body.Humanoid

	if humanoid.Sit or humanoid.Health <= 0 or body.Root.Anchored then return true end

	if Config.UprightDuringImpulse then
		local impulse = controller.PhysicsService.GetImpulse(body.Root)
		if impulse and impulse.Enabled then return true end
	end

	return controller.StatusService:CheckStatuses(controller.Character, Config.UprightStatuses)
end

function LeanComponent:Update(controller, dt: number, turn: number)
	Others.Step(dt)

	if not controller or not controller.Character then return end

	local state = controller:Scope(SCOPE)

	if not state.body then
		state.body = Body.Of(controller.Character)
	end

	local body: Types.Body? = state.body
	if not body or not Body.Valid(body) then return end

	if controller.Character:GetAttribute(Config.OwnerAttribute) ~= nil then
		Body.Clear(body)
		return
	end

	Body.Measure(body, dt, true)
	Body.Lean(body, dt, heldUpright(controller, body), turn, Body.Peeking(body, controller:Scope(Config.Peek.Scope).Share))
end

function LeanComponent:Init(controller)
	if not controller.Character then return end

	LeanComponent.Reset(controller)
	controller:Scope(SCOPE).body = Body.Of(controller.Character)
end

function LeanComponent.Reset(controller)
	if not controller then return end

	local state = controller:Scope(SCOPE)
	local body: Types.Body? = state.body

	if body and Body.Valid(body) then
		Body.Clear(body)
	end

	state.body = nil
end

return LeanComponent
