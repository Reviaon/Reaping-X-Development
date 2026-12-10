local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")

local Config = require("./Config")
local Types = require("../../Types")
local Weapon = require("../../Weapon")

local Phase = {}

local function idleSheet(controller, state, style: Types.CursorStyle): string
	if state.nocked or not style.Unnocked then return style.Idle end
	if style.Empty and not AmmoService.CanDraw(controller.Character) then return style.Empty end

	return style.Unnocked
end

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
	local style = Phase.StyleOf(controller)
	if not style or not controller.Character then return nil end

	if state.phase == "Idle" then
		return { Sheet = idleSheet(controller, state, style) }
	end

	local sheet = (style :: any)[state.phase] :: string?
	if not sheet then return nil end

	return { Sheet = sheet, Token = state.phaseStart, Progress = progressOf(state) }
end

return Phase
