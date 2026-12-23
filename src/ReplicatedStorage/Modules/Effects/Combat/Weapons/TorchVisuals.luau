--[[@
	**Torch swings**: no slash of its own yet, only the swing's sound on its frame
	- **Frames** are the Dagger's, whose clips the torch borrows
	- **To add a slash:** set `Assets` to its folder, as the other weapons do
]]
local TorchVisuals = {}

local VisualsCore = require("../VisualsCore")

TorchVisuals.Settings = {
	FPS = 60,
	Frames = { 23, 27, 16, 25, 27 }, --@ impulse_delay x 60fps, from Libraries/WeaponsLibrary/Torch
}

TorchVisuals.Attack = function(controller)
	VisualsCore.Attack(controller, TorchVisuals.Settings)
end

return TorchVisuals
