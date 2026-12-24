local DisasterTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster/Types")

export type Definition = DisasterTypes.Definition
export type Plan = DisasterTypes.Plan

export type Kind = {
	Step: (plan: Plan, definition: Definition, elapsed: number) -> (),
	End: () -> (),
}

return {}
