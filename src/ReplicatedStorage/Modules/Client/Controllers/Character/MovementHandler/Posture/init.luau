local RunService = game:GetService("RunService")

local Config = require("@self/Config")

export type Component = {
	Activate: (self: any, controller: any, fade: number?, onEnd: ((reason: string) -> ())?) -> boolean?,
	Deactivate: (self: any, controller: any, fade: number?) -> (),
}

export type Components = { [string]: any }

type State = {
	held: { [string]: number },
	owner: string?,
	carry: RBXScriptConnection?,
}

local Posture = {}

local function stateOf(controller): State
	local state = controller:Scope(Config.Scope)
	state.held = state.held or {}
	return state
end

local function componentOf(components: Components, name: string): Component?
	local componentName = Config.Postures[name]
	return if componentName then components[componentName] else nil
end

local function latest(state: State): string?
	local best: string? = nil
	local since = -math.huge

	for name, at in state.held do
		if at > since then
			best, since = name, at
		end
	end

	return best
end

local function moving(controller): boolean
	local humanoid = controller.Humanoid
	return humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0
end

local function stopCarry(state: State)
	if state.carry then
		state.carry:Disconnect()
		state.carry = nil
	end
end

local function wantedOf(state: State): string?
	return if state.carry then Config.Slide.From else latest(state)
end

local function resolve(controller, components: Components, owner: string?, wanted: string?): (string?, boolean)
	local slide = Config.Slide
	local slider = componentOf(components, slide.Name)

	if not (slider and wanted == slide.Into) then return wanted, false end
	if owner == slide.Name and slider:IsActive(controller) then return owner, true end
	if owner == slide.From and slider:CanActivate(controller) then return slide.Name, false end

	return wanted, false
end

function Posture.Settle(controller, components: Components)
	local state = stateOf(controller)
	local owner = state.owner
	local wanted, keep = resolve(controller, components, owner, wantedOf(state))
	if keep then return end

	local slide = Config.Slide
	local fade = if owner and wanted and owner ~= wanted then Config.Fade else nil

	if wanted == slide.Name then
		fade = slide.Fade
	end

	if owner and owner ~= wanted then
		local outgoing = componentOf(components, owner)
		if outgoing then outgoing:Deactivate(controller, fade) end
	end

	state.owner = wanted
	if not wanted then return end

	local incoming = componentOf(components, wanted)
	if not incoming then return end

	if wanted ~= slide.Name then
		incoming:Activate(controller, fade)
		return
	end

	local started = incoming:Activate(controller, fade, function(reason: string)
		if slide.CarryOn[reason] and moving(controller) then
			stopCarry(state)

			state.carry = RunService.Heartbeat:Connect(function()
				if moving(controller) then return end

				stopCarry(state)
				Posture.Settle(controller, components)
			end)
		elseif reason == "Jump" then
			state.held[slide.Into] = nil
		end

		Posture.Settle(controller, components)
	end)

	if not started then
		state.owner = slide.Into

		local crouch = componentOf(components, slide.Into)
		if crouch then
			crouch:Activate(controller, fade)
		end
	end
end

function Posture.Hold(controller, components: Components, name: string)
	local state = stateOf(controller)

	if not state.held[name] then
		state.held[name] = os.clock()
		stopCarry(state)
	end

	Posture.Settle(controller, components)
end

function Posture.Release(controller, components: Components, name: string)
	stateOf(controller).held[name] = nil
	Posture.Settle(controller, components)
end

function Posture.Refresh(controller, components: Components)
	if next(stateOf(controller).held) == nil then return end

	Posture.Settle(controller, components)
end

function Posture.Reset(controller)
	local state = stateOf(controller)
	table.clear(state.held)
	stopCarry(state)
	state.owner = nil
end

return Posture
