--[[@
	**Face**: what is written on a prompt's key, for whatever the player is holding
	- **Keyboard** follows their own layout, **gamepad** their own controller: a letter where the button has one, its picture where it doesn't
]]
local UserInputService = game:GetService("UserInputService")

local Config = require("./Config")
local Types = require("./Types")

local Face = {}

local Preferred = (Enum :: any).PreferredInput

local function keyboard(code: Enum.KeyCode): Types.Face
	local text = Config.Names[code.Name] or UserInputService:GetStringForKeyCode(code)
	text = if text == "" then code.Name else text

	return { Text = text, Wide = if #text > 1 then Config.Key.Tall + (#text - 1) * 7 else nil }
end

local function gamepad(code: Enum.KeyCode): Types.Face
	local text = Config.Pad[UserInputService:GetStringForKeyCode(code)]
	if text then return { Text = text, Wide = if #text > 1 then 34 else nil } end

	return { Image = UserInputService:GetImageForKeyCode(code) }
end

function Face.Of(prompt: ProximityPrompt, input: EnumItem): Types.Face
	if input == Preferred.Touch then return if prompt.HoldDuration > 0 then Config.Taps.Hold else Config.Taps.Tap end
	if input == Preferred.Gamepad then return gamepad(prompt.GamepadKeyCode) end

	return keyboard(prompt.KeyboardKeyCode)
end

return Face
