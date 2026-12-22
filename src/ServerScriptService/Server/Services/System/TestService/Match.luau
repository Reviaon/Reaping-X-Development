local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Types = require("./Types")

local Match = {}

local expected: Types.Match? = nil
local opening: string? = nil

local function start(arena: string)
	Jloader.GetService("FeatureService"):Start(arena)
end

function Match.Expect(arena: string, map: string)
	expected = { Arena = arena, Map = map }
	opening = nil
end

function Match.Cancel()
	expected = nil
end

function Match.Gather(map: string, lineup: Types.Lineup)
	local match = expected
	if not match or match.Map ~= map then return end

	local platforms: { [Player]: Instance } = {}

	for player, seat in lineup.Seats do
		if seat.Slot == 0 then
			platforms[player] = seat.Stand.Platform
		end
	end

	local seated = Jloader.GetService("OpeningService"):Gather(Players:GetPlayers(), {
		Root = Jloader.GetService("MapService"):Root(map),
		At = platforms,
		Await = true,
	})

	if seated > 0 then
		opening = match.Arena
	end
end

function Match.Begin(map: string)
	local match = expected
	if not match or match.Map ~= map then return end

	expected = nil

	if not opening or not Jloader.GetService("OpeningService"):Begin() then
		opening = nil
		start(match.Arena)
	end
end

function Match.Follow()
	local OpeningService = Jloader.GetService("OpeningService")

	local function over()
		local arena = opening
		opening = nil

		if arena then
			start(arena)
		end
	end

	OpeningService.Finished:Connect(over)
	OpeningService.Stopped:Connect(over)
end

return Match
