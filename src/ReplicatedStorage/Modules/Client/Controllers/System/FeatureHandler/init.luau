--[[@
	**FeatureHandler**: draws arenas' own map functionality on this client (`FeatureService` plans it on the server)
	- **Kinds** (`Kinds/<Kind>`): each module with a `Run` is started once; a kind the server plans for every client to draw (`Gate`) lives here under the same name as in `FeatureService/Kinds`. A kind with nothing to draw needs no module here
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local FeatureHandler = Jloader.CreateHandler({ Name = script.Name })

local Types = require("@self/Types")

local started = false

function FeatureHandler:Load()
	if started then return end
	started = true

	for _, module in script:WaitForChild("Kinds"):GetChildren() do
		if not module:IsA("ModuleScript") then continue end

		local loaded, kind = pcall(require, module)

		if loaded and type(kind) == "table" and type((kind :: Types.Kind).Run) == "function" then
			task.spawn((kind :: Types.Kind).Run)
		else
			warn(`[FeatureHandler] Kind "{module.Name}" failed to load: {kind}`)
		end
	end
end

return FeatureHandler
