--[[@
	**Case**: a case lying in the world (`Libraries/CaseLibrary`) that gives one random thing from its contents
	- The model is `Storage.Models.Cases.<Model>`; the case is named by its library module (`pickup Case General`)
	- **Rolling:** contents are weighted against each other; one without an `Item` is any of its kind's items, sharing its weight. `Roll` rolls details such as a weapon's tier
	- Anything the player isn't allowed to take (`PickupLibrary` rules: a weapon and tier they already carry) is rolled again from what's left; if nothing's left, the case stays
	- What comes out is handed over by its own kind, as if it had been picked up
	- **A fixed case** has `Config.Case.Holds` details (`HoldsKind`, `HoldsItem`) and gives exactly that, with its other details (a `Tier`); details it lacks are rolled as the case's matching content would roll them
]]
local Config = require("../Config")
local Registry = require("../Registry")
local Types = require("../Types")

local Cases = require("@self/Cases")
local Roll = require("@self/Roll")

local Case = {}

function Case.Items(): { string }
	return Cases.Names()
end

local function holding(details: Types.Details): (string?, string?, Types.Details)
	local holds = Config.Case.Holds
	local kind = details[holds.Kind]
	local item = details[holds.Item]
	local rest: Types.Details = table.clone(details)

	rest[holds.Kind] = nil
	rest[holds.Item] = nil

	if typeof(kind) ~= "string" or typeof(item) ~= "string" then return nil, nil, rest end

	return kind, item, rest
end

function Case.Make(item: string, details: Types.Details): Types.Made?
	local case = Cases.Find(item)
	local model = Cases.Model(item)
	if not case or not model then return nil end

	local heldKind, heldItem, given = holding(details or {})

	return {
		Instance = model:Clone(),
		Label = case.Label or item,

		Give = function(player: Player, character: Model): boolean
			local choice = if heldKind and heldItem
				then Roll.Fixed(player, case, heldKind, heldItem, given)
				else Roll.Pick(player, case)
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
