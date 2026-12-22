local Types = require("../Types")

return {
	Materials = { Enum.Material.LeafyGrass },
	Variants = { "StylizedLeaf", "StylizedLeaf2" }, --@ MaterialVariants that mark a part as this, whatever its material
	Sound = "Sand",
	Depth = 1.4,
	Quiver = 0.7,

	Chips = {
		{
			Count = NumberRange.new(5, 9),
			Least = Vector3.new(0.12, 0.02, 0.16),
			Most = Vector3.new(0.24, 0.03, 0.34),
			Speed = NumberRange.new(4, 13),
			Spread = 60,
			Life = NumberRange.new(0.9, 1.8),
			Shade = 1,
			Fall = 12, --@ Studs a second squared they are pulled down; other debris takes `ProjectileService.Config.Chips.Fall`
			Drag = 3.5, --@ How quickly the air takes their speed
		},
	},

	Puffs = {},
} :: Types.Surface
