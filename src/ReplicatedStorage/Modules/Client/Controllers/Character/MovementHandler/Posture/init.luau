local Config = require("@self/Config")

export type Component = {
	Activate: (self: any, controller: any, fade: number?) -> (),
	Deactivate: (self: any, controller: any, fade: number?) -> (),
}

export type Components = { [string]: any }

type State = {
	held: { [string]: number },
	owner: string?,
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

function Posture.Settle(controller, components: Components)
	local state = stateOf(controller)
	local wanted = latest(state)
	local owner = state.owner
	local fade = if owner and wanted and owner ~= wanted then Config.Fade else nil

	if owner and owner ~= wanted then
		local outgoing = componentOf(components, owner)
		if outgoing then outgoing:Deactivate(controller, fade) end
	end

	state.owner = wanted
	if not wanted then return end

	local incoming = componentOf(components, wanted)
	if incoming then incoming:Activate(controller, fade) end
end

function Posture.Hold(controller, components: Components, name: string)
	local state = stateOf(controller)

	if not state.held[name] then
		state.held[name] = os.clock()
	end

	Posture.Settle(controller, components)
end

function Posture.Release(controller, components: Components, name: string)
	stateOf(controller).held[name] = nil
	Posture.Settle(controller, components)
end

function Posture.Reset(controller)
	local state = stateOf(controller)
	table.clear(state.held)
	state.owner = nil
end

return Posture
