local Types = require("./Types")

return {
	Library = { "Libraries", "SupplyLibrary" }, --@ Under ReplicatedStorage; one module per supply
	Models = { "Storage", "Models", "Supplies" }, --@ Under ReplicatedStorage; `<Supply>` is a folder of the looks it can lie on the ground in, one picked for each
	Count = "Count", --@ Attribute on a supply's Tool: how many are in the stack
	Changed = "SuppliesChanged", --@ Attribute on the character, moved on each time a stack grows or shrinks
	Used = "Used", --@ Detail of a pickup that came out of someone's hand, so it lies as it was held
} :: Types.Config
