local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")

local Config = require("./Config")
local Types = require("../../Types")
local Weapon = require("../../Weapon")

local Phase = {}

local function progressOf(state): number
	local length = state.phaseLength
	if typeof(length) ~= "number" or length <= 0 then return 1 end

	return math.clamp((os.clock() - (state.phaseStart or 0)) / length, 0, 1)
end

function Phase.StyleOf(controller): Types.CursorStyle?
	local _, settings, name = Weapon.Of(controller)
	if not settings or not name then return nil end

	return Config.Styles[name]
end

function Phase.Resolve(controller, state): Types.SightView?
	local character = controller.Character
	local style = Phase.StyleOf(controller)
	if not style or not character then return nil end

	return {
		Sight = style.Sight,
		Phase = state.phase,
		Progress = if state.phase == "Idle" then 0 else progressOf(state),
		Nocked = state.nocked,
		Arrows = AmmoService.Count(character),
		Capacity = AmmoService.Capacity(character),
		Steady = controller.StatusService:CheckStatuses(character, Config.Steady),
		Drops = state.drops,
	}
end

return Phase
