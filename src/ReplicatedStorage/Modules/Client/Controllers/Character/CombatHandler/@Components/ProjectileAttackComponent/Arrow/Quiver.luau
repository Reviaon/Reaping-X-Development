local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")

local Config = require("../Config")

type Taken = {
	Arrow: BasePart,
	Drawn: number,
	At: number,
}

local Quiver = {}

function Quiver.Return(state)
	local taken: Taken? = state.taken
	if not taken then return end

	taken.Arrow.LocalTransparencyModifier = 0
	state.taken = nil
end

function Quiver.Update(character: Model, state)
	local inHand = state.phase == "Reloading" and state.shown == true
	local taken: Taken? = state.taken

	if taken and not inHand then
		local committed = AmmoService.Drawn(character) ~= taken.Drawn

		if committed or not state.nocked or os.clock() - taken.At > Config.QuiverCommit then
			Quiver.Return(state)
		end
	elseif taken then
		taken.At = os.clock()
	elseif inHand then
		local count = AmmoService.Count(character)
		local arrow = count and AmmoService.Slot(character, count)

		if arrow then
			state.taken = { Arrow = arrow, Drawn = AmmoService.Drawn(character), At = os.clock() }
		end
	end

	if state.taken then
		state.taken.Arrow.LocalTransparencyModifier = 1
	end
end

return Quiver
