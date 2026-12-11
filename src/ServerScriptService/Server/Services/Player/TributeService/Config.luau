return {
	Attribute = "Arena", --@ On a player: the arena they are a tribute of; kept after they die, so they still hear that arena's cannons
	CountPrefix = "Tributes", --@ Workspace attribute per arena (e.g. `TributesForest`) holding how many of its tributes are alive
	JoinOnSpawn = true, --@ Until rounds exist, every spawn joins the server's current arena
	QuitFires = false, --@ A living tribute who leaves the game also fires a cannon
	SpawnWait = 10, --@ Seconds a new character is given to load its Humanoid before it is skipped
}
