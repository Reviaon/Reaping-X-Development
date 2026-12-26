local Types = require("./Types")

return {
	Centre = "Centre", --@ Part in each gear model standing exactly where the limb it hangs on goes
	LimbAttribute = "Limb", --@ On a gear model: the limb it hangs on
	DefaultLimb = "Torso",
	BodyLimbs = { "Torso", "Left Leg", "Right Leg" }, --@ Limbs a new body is waited on for before gear goes on
	BodyTimeout = 10, --@ Most seconds each is waited for
	Pivot = "Pivot", --@ Attachment on a gear part it sways around; without one it sways around its middle

	Joint = "GearJoint",
	SwayTag = "GearSway", --@ CollectionService tag on joints the wearer's own client may move
	SwayAttribute = "Sway", --@ On those joints: the `GearHandler` profile that moves them

	Weapon = "WeaponId", --@ On a Tool named something other than its weapon (`Rock x3`): the weapon it is
	Item = "Item", --@ On a Tool that isn't a weapon: what kind of item it is (`Placeable`); combat and weapon rigs skip it
} :: Types.Config
