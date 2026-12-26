--[[@
	**Draw**: the bow's way of shooting (`projectile`)
	- **Left click** held draws, then holds the aim; letting go looses the arrow, and one let go mid-draw looses as the draw ends
	- **Right click** cancels
	- After a shot, keeping left click held loads another arrow and draws again
	- **R** loads an arrow without drawing it (`Reload`); pressed as an arrow is loosed, it loads the next one right after
]]
local UserInputService = game:GetService("UserInputService")

local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")

local Cycle = require("../Shooting/Cycle")
local Types = require("../Types")

local Draw = {}

local TRIGGER = Enum.UserInputType.MouseButton1
local CANCEL = Enum.UserInputType.MouseButton2

function Draw.Ready(controller, state): boolean
	if state.blocked and not state.reload then return false end

	return state.nocked or AmmoService.CanDraw(controller.Character)
end

function Draw.Start(state): string
	state.held = not state.reload
	state.reload = false

	return if state.nocked then "Drawing" else "Reloading"
end

function Draw.Press(controller, state, button: Types.Button, begin: Types.Begin): boolean
	if button == TRIGGER then
		if state.style == Draw then
			state.held = true
		else
			begin()
		end

		return true
	end

	if button ~= CANCEL or state.style ~= Draw then return false end

	state.blocked = state.held
	Cycle.Cancel(controller, state)

	return true
end

function Draw.Release(controller, state, button: Types.Button): boolean
	if button ~= TRIGGER then return false end

	state.held = false
	state.blocked = false

	if state.style ~= Draw then return false end

	if state.phase == "Drawing" then
		state.queued = true
	elseif state.phase == "Holding" then
		Cycle.Enter(controller, state, "Firing")
	end

	return false
end

function Draw.Reload(_controller, state, begin: Types.Begin)
	if state.phase == "Firing" then
		state.reload = true
	elseif state.phase == "Idle" and not state.nocked then
		state.reload = true
		begin()
		state.reload = false
	end
end

function Draw.Step(controller, state)
	if state.held and not UserInputService:IsMouseButtonPressed(TRIGGER) then
		Draw.Release(controller, state, TRIGGER)
	end
end

function Draw.Loosed(_controller, state)
	state.nocked = false
end

function Draw.Next(controller, state): string?
	if state.phase == "Reloading" then
		state.nocked = true
		return if state.held then "Drawing" else nil
	end

	local wanted = state.held or state.reload
	state.reload = false

	return if wanted and AmmoService.CanDraw(controller.Character) then "Reloading" else nil
end

function Draw.Stopped(state)
	state.reload = false

	if state.phase == "Firing" and not state.released then
		state.nocked = true
	elseif state.phase == "Reloading" then
		state.nocked = false
	end
end

return Draw :: Types.Style
