local Types = require("./Types")

return {
	Backpacks = { "Storage", "Models", "Backpacks" }, --@ Under ReplicatedStorage: one gear model per backpack, a `Centre` where the torso goes and the bag at its offset (Jae's, place-only)
	Default = "Backpack", --@ Model every tribute wears
	Worn = "Backpack", --@ Model inside the character holding the worn bag
	NameAttribute = "Backpack", --@ On the worn model: which backpack it is

	Dropped = { --@ On a tribute's death the bag comes off and falls by their body, to be looted later
		Folder = { "World", "Visuals" }, --@ Under Workspace, with the other things lying around (arrows, weapons)
		Name = "DroppedBackpack",
		Tag = "DroppedBackpack", --@ CollectionService tag on every dropped bag, for the looting to come
		Group = "Dropped", --@ CollisionService group: it lies on the ground but passes through bodies and corpses (falling out of a ragdolling body flung it 65 studs before)
		Owner = "BackpackOwner", --@ Attribute: UserId of the tribute it came off
		Arena = "BackpackArena", --@ Attribute: the arena they died in
		DroppedAt = "BackpackDroppedAt", --@ Attribute: server time it dropped
		Toss = 6, --@ Studs a second it is thrown back off the body
		Lift = 4, --@ Studs a second it is thrown up
		Spin = 3, --@ Radians a second it tumbles at most
	},
} :: Types.Config
