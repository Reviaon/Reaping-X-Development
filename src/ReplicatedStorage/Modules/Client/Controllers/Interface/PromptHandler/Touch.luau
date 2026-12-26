--[[@
	**Touch**: the part of a prompt a finger can press, never smaller than `Config.Touch`
]]
local Config = require("./Config")

local Touch = {}

function Touch.new(parent: Instance, prompt: ProximityPrompt): TextButton
	local button = Instance.new("TextButton")
	button.Name = "Touch"
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.BackgroundTransparency = 1
	button.Text = ""
	button.Selectable = false
	button.Visible = false
	button.ZIndex = 4

	local down = false

	button.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch or input.UserInputState ~= Enum.UserInputState.Begin then return end

		down = true
		prompt:InputHoldBegin()
	end)

	button.InputEnded:Connect(function(input)
		if not down or input.UserInputType ~= Enum.UserInputType.Touch then return end

		down = false
		prompt:InputHoldEnd()
	end)

	button.Parent = parent

	return button
end

function Touch.Fit(button: TextButton, shown: boolean, across: number, unit: number)
	button.Visible = shown
	if not shown then return end

	local side = Config.Touch * unit
	button.Position = UDim2.fromOffset(0, -side / 2)
	button.Size = UDim2.fromOffset(math.max(side, across), side + Config.Caption.Drop * unit / 2)
end

return Touch
