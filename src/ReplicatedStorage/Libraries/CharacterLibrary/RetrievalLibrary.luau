--[[@
	**RetrievalLibrary**: the flight plan the server sends for each body the helicopter collects
	- **One message per flight:** every time is server time (`workspace:GetServerTimeNow()`), so every client flies the same helicopter from it with nothing else sent
	- **Phases:** in from `Spawn` to `Hover` (`Start` → `Arrive`), steadying (→ `Settled`), stretcher down to `Ground` (→ `Lowered`), the body loaded (→ `Grabbed`), stretcher up (→ `Raised`), stowed (→ `Leave`), out to `Exit` (→ `Gone`)
]]
export type Plan = {
	Id: number,
	Seed: number,
	Spawn: Vector3,
	Hover: Vector3,
	Exit: Vector3,
	Ground: Vector3,
	Start: number,
	Arrive: number,
	Settled: number,
	Lowered: number,
	Grabbed: number,
	Raised: number,
	Leave: number,
	Gone: number,
}

return {}
