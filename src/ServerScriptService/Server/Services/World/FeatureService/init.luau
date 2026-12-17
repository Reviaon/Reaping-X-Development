--[[@
	**FeatureService**: an arena's own map functionality, run on match events (Jae: every arena has its own, some reusable)
	- **Listed per arena** (`EnvironmentLibrary/Arenas/<Arena>.Features`, by name): each names a `Kind`, the event it runs `On`, the `Path` to its instance in the map, and its kind's `Settings`
	- **Kinds** (`Kinds/<Kind>`): a reusable behaviour (`Gate`) or one arena's own; a new one is a new module here (and in `FeatureHandler/Kinds` if clients draw it), found by name, with no change to this service
	- **Start** (`Start(arena)`): a match starting there runs its `On = "Start"` features once the map is fully built (when the tributes are let off their platforms), after `Config.Delay`; a map reused from an earlier match is reset by each kind first. `Started` fires after
	- **Other events** (`Fire(arena, event)`): for whatever comes next (the round system's phases, nightfall); returns how many features ran
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Match = require("@self/Match")
local Run = require("@self/Run")

local FeatureService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Basic = { "Started" } },
})

local followed = false

function FeatureService:Start(arena: string)
	Match.Start(self, arena)
end

function FeatureService:Fire(arena: string, event: string): number
	return Run.Event(arena, event)
end

function FeatureService:Init()
	if followed then return end
	followed = true

	Match.Follow(self)
end

return FeatureService
