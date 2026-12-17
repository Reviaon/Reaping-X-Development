--[[@
	**Case**: a case lying in the world (`Libraries/CaseLibrary`) that gives one random thing from its contents
	- The model is `Storage.Models.Cases.<Model>`; the case is named by its library module (`pickup Case General`)
	- **Rolling:** contents are weighted against each other; one without an `Item` is any of its kind's items, sharing its weight. `Roll` rolls details such as a weapon's tier
	- Anything the player isn't allowed to take (`PickupLibrary` rules: a weapon and tier they already carry) is rolled again from what's left; if nothing's left, the case stays
	- What comes out is handed over by its own kind, as if it had been picked up
]]
local Registry = require("../Registry")
local Types = require("../Types")

local Cases = require("@self/Cases")
local Roll = require("@self/Roll")

local Case = {}

function Case.Items(): { string }
	return Cases.Names()
end

function Case.Make(item: string): Types.Made?
	local case = Cases.Find(item)
	local model = Cases.Model(item)
	if not case or not model then return nil end

	return {
		Instance = model:Clone(),
		Label = case.Label or item,

		Give = function(player: Player, character: Model): boolean
			local choice = Roll.Pick(player, case)
			if not choice then return false end

			local maker = Registry.Find(choice.Kind)
			local made = maker and maker.Make(choice.Item, choice.Details)
			if not made then return false end

			local given = made.Give(player, character)
			made.Instance:Destroy()

			return given
		end,
	}
end

return Case
