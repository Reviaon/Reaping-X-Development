--[[@
	**Pull**: how far a weapon is drawn and whether it is loaded, read from the view it presents
]]
local Types = require("./Types")

local Pull = {}

function Pull.Of(view: Types.CursorView, loosed: boolean): number?
	if view.Phase == "Drawing" then return math.clamp(view.Progress or 0, 0, 1) end
	if view.Phase == "Holding" or (view.Phase == "Firing" and not loosed) then return 1 end

	return nil
end

function Pull.Loaded(view: Types.CursorView): number
	if view.Phase == "Reloading" then return math.clamp(view.Progress or 0, 0, 1) end

	return if view.Nocked == false and view.Phase == "Idle" then 0 else 1
end

return Pull
