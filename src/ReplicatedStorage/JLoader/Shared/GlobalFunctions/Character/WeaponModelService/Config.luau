local Types = require("./Types")

return {
	Rigs = { "Storage", "Rigs" }, --@ Under ReplicatedStorage; a native tier's mesh comes from its weapon's rig
	OffsetAttribute = "RigOffset", --@ On a tier's model: its offset from the rig's mesh, as in the hand
	Limbs = { --@ Rig parts that are never the weapon
		Head = true,
		Torso = true,
		["Left Arm"] = true,
		["Right Arm"] = true,
		["Left Leg"] = true,
		["Right Leg"] = true,
	},
	Kept = { "SurfaceAppearance", "Bone", "DataModelMesh", "Decal" }, --@ Classes a copy keeps; nocked arrows, effects and joints go
} :: Types.Config
