--[[@
	**RetrievalLibrary**: the flight plan the server sends for each body the helicopter collects
	- **One message per flight:** every time is server time (`workspace:GetServerTimeNow()`), so every client flies the same helicopter from it with nothing else sent
	- **Phases:** in from `Spawn` to `Hover` (`Start` → `Arrive`), steadying (→ `Settled`), hatch doors open (→ `Opened`), claw down to `Ground` (→ `Lowered`), jaws shut on the body (→ `Grabbed`), claw up (→ `Raised`), hatch doors shut (→ `Shut`), a beat (→ `Leave`), out to `Exit` (→ `Gone`)
	- **`Path`, `Floors`:** the way in, `Spawn` to `Hover`, as evenly spaced points it is smoothed through (`Carrier/Approach`), and the highest thing under each (ground, treetops, water)
	- **`Along`:** the way the body lies, which the claw lines its jaws up with
]]
export type Plan = {
	Id: number,
	Seed: number,
	Spawn: Vector3,
	Hover: Vector3,
	Exit: Vector3,
	Path: { Vector3 },
	Floors: { number },
	Ground: Vector3,
	Along: Vector3,
	Start: number,
	Arrive: number,
	Settled: number,
	Opened: number,
	Lowered: number,
	Grabbed: number,
	Raised: number,
	Shut: number,
	Leave: number,
	Gone: number,
}

return {}
