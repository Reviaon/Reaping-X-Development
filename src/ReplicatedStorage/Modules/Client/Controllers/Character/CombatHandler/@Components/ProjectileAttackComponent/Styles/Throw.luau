--[[@
	**Throw**: how throwable weapons are thrown (`throw`)
	- **Right click** held winds up, then holds the aim; letting go cancels, and the weapon swings as usual again
	  - Pressed mid-swing or while stunned, it winds up once that's over, if it's still held
	  - With ShiftLock on, a quick tap (`Config.Throw.Tap`) still does what right click normally does (push or tackle), so the windup waits that long
	- **Left click** throws, and one clicked mid-windup throws as the windup ends. After that click, letting go of right click doesn't cancel
	  - It has to be a new click, so one already held from swinging never throws
	- **Once thrown** the weapon is gone from the hand at once (`Hand`); the throw's last frames play out after the server takes it
	  - If the server refuses, it comes back, and this client's copy goes
]]
local UserInputService = game:GetService("UserInputService")

local Config = require("../Config")
local Cycle = require("../Shooting/Cycle")
local Hand = require("../Arrow/Hand")
local Types = require("../Types")
local Weapon = require("../Weapon")

local Throw = {}

local AIM = Enum.UserInputType.MouseButton2
local THROW = Enum.UserInputType.MouseButton1

local function committed(state): boolean
	return state.queued or state.phase == "Firing"
end

local function windupDelay(controller): number
	local locked = controller.StatusService:CheckStatuses(controller.Character, { ShiftLock = true })
	return if locked then Config.Throw.Tap else 0
end

function Throw.Ready(_controller, state): boolean
	return not Hand.Waiting(state)
end

function Throw.Start(state): string
	state.fresh = not UserInputService:IsMouseButtonPressed(THROW)

	return "Drawing"
end

function Throw.Press(controller, state, button: Types.Button, begin: Types.Begin): boolean
	if button == THROW then
		if state.style ~= Throw then return false end

		if state.fresh and state.phase == "Drawing" then
			state.queued = true
		elseif state.fresh and state.phase == "Holding" then
			Cycle.Enter(controller, state, "Firing")
		end

		return true
	end

	if button ~= AIM or Weapon.Cancelled(controller) then return false end

	state.wanted = os.clock()
	Throw.Poll(controller, state, begin)

	return true
end

function Throw.Release(controller, state, button: Types.Button): boolean
	if button ~= AIM then return false end

	local wanted = state.wanted
	state.wanted = nil

	if state.style == Throw then
		if not committed(state) then
			Cycle.Cancel(controller, state)
		end

		return false
	end

	return wanted ~= nil and os.clock() - wanted < Config.Throw.Tap
end

function Throw.Poll(controller, state, begin: Types.Begin)
	if not state.wanted or state.phase ~= "Idle" or not controller.Character then return end

	if not UserInputService:IsMouseButtonPressed(AIM) then
		if os.clock() - state.wanted > Config.Throw.Tap then
			state.wanted = nil
		end

		return
	end

	if os.clock() - state.wanted >= windupDelay(controller) then
		begin()
	end
end

function Throw.Step(controller, state)
	if not UserInputService:IsMouseButtonPressed(THROW) then
		state.fresh = true
	end

	if not committed(state) and not UserInputService:IsMouseButtonPressed(AIM) then
		Throw.Release(controller, state, AIM)
	end
end

function Throw.Loosed(controller, state)
	Weapon.Keep(controller, state)
	Hand.Empty(controller.Character, state)
end

function Throw.Next(): string?
	return nil
end

function Throw.Stopped() end

return Throw :: Types.Style
