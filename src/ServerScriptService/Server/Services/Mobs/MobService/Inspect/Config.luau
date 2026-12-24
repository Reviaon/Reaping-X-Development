return {
	Radius = 120, --@ Studs around the caller a mob must be within to be inspected
	StateAttribute = "MobState", --@ Set on every mob model to its current state name
	Sections = { "State", "Threat", "Sight", "Path", "Vault", "Team", "Hunt" }, --@ Report order when no section is named
	Overhead = { { "State", "Threat", "Sight" }, { "Team", "Hunt", "Path", "Vault" } }, --@ Rows of section briefs shown over each mob while debug mode is on
	History = 10, --@ States each mob remembers entering, for `ai why`
	Separator = " · ", --@ Joins the briefs within one overhead row
}
