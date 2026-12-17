local PlacementTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules/Types")

export type Motion = {
	Ready: boolean,
	Position: Vector3,
	Velocity: Vector3,
	Rotation: CFrame,
	Lean: Vector3,
	LeanVelocity: Vector3,
}

export type Session = {
	Tool: Tool,
	Name: string,
	Spec: PlacementTypes.Spec,
	Footprint: PlacementTypes.Footprint,
	Ghost: Model,
	Motion: Motion,
	Turn: number,
	TurnHeldAt: number?,
	Target: CFrame?,
	Problem: PlacementTypes.Problem?,
	Painted: boolean?,
	SentAt: number,
	Connections: { RBXScriptConnection },
}

export type Config = {
	Ghost: {
		Name: string,
		Folder: { string },
		Material: Enum.Material,
		Transparency: number,
		Shadow: boolean,
		Fits: Color3,
		Blocked: Color3,
	},
	Reach: number,
	Settle: {
		Reach: number,
		MaxBend: number,
	},
	Turn: {
		Key: Enum.KeyCode,
		Step: number,
		Hold: number,
		Spin: number,
	},
	Follow: {
		Stiffness: number,
		Damping: number,
		Turn: number,
		Snap: number,
		MaxStep: number,
		SubStep: number,
	},
	Lean: {
		PerAccel: number,
		MaxAngle: number,
		Stiffness: number,
		Damping: number,
	},
	Cooldown: number,
	Landing: {
		Height: number,
		Fall: number,
		Shake: number,
		Shift: number,
		Tilt: number,
		Rate: number,
	},
}

return {}
