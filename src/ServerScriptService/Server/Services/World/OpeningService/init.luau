--[[@
	**OpeningService**: the arena's opening scene; each tribute stands in a room below the arena, the glass closes round them and a piston lifts their platform up into it
	- **Gather** (`Gather(players, options?)`) lowers every tribute room under `options.Root` (else the whole Workspace) and holds one player in each. It returns how many were given a room, and a problem if someone wasn't
	  - `At` gives a player the room inside a certain platform; without it they fill the rooms in order
	  - `Await` keeps a room for a player whose body isn't in yet, for up to `Config.SeatTimeout` after `Begin`
	- **Begin** waits `Config.Wait`, then runs every gathered room together, empty ones too. `Play` is both at once
	- **Held:** tributes can't move, act or be hit from being placed until they're let go at the top (`StatusLibrary.InOpening`); clients hold them in first person (`OpeningHandler`)
	- **Rooms** are any models named `TributeRoom`, laid out as `GlobalFunctions/World/Opening/Config` says. A built map's rooms start with their platforms already up, so the arena is whole when no scene plays
	- **Stop** ends the scene wherever it is and puts the rooms back to how they were. In a map's rooms players end up on their raised platforms; in a loose test room they go back to where they stood. A map taken away mid-scene stops it too
	- `Risen(players)` fires as the platforms reach the top, `Finished(players)` once they're let go: the countdown's hooks. `Stopped` fires instead of `Finished` when the scene is cut short in rooms that still stand
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Opening = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Opening")

local Config = require("@self/Config")
local Riders = require("@self/Riders")
local Rooms = require("@self/Rooms")
local Types = require("@self/Types")

local OpeningService = Jloader.CreateService({ Name = script.Name })

OpeningService.Risen = Jloader.GlobalFunctions.Signal.new()
OpeningService.Finished = Jloader.GlobalFunctions.Signal.new()
OpeningService.Stopped = Jloader.GlobalFunctions.Signal.new()

local scene: Types.Scene? = nil

local function forget(mine: Types.Scene)
	scene = nil
	mine.Open = false

	for _, connection in mine.Connections do
		connection:Disconnect()
	end
end

local function putBack(mine: Types.Scene, rider: Types.Rider)
	if rider.Player.Character ~= rider.Character or Riders.Problem(rider.Player) then return end

	if not rider.Raised then
		rider.Character:PivotTo(rider.Back)
	elseif not mine.Done then
		rider.Root.CFrame = Opening.StandAt(rider.Rest, Opening.ReadPlan(rider.Room), math.huge, rider.Height)
	end
end

local function close(mine: Types.Scene, gone: boolean)
	forget(mine)

	for _, space in mine.Spaces do
		if space.Raised then
			Rooms.Raise(space.Room, space.Rest)
		else
			Rooms.Lower(space.Room, space.Rest)
		end
	end

	for _, rider in mine.Riders do
		putBack(mine, rider)
		Riders.Release(rider)
	end

	if not gone and not mine.Done then
		OpeningService.Stopped:Fire()
	end
end

local function seatAll(mine: Types.Scene)
	for _, seat in mine.Seats do
		mine.Awaiting[seat.Player] = true

		task.spawn(function()
			local rider = Riders.Seat(seat, function(): boolean
				return scene == mine and mine.Open
			end)

			mine.Awaiting[seat.Player] = nil

			if rider then
				table.insert(mine.Riders, rider)
			end
		end)
	end
end

local function aboard(mine: Types.Scene): { Player }
	local players: { Player } = {}

	for _, rider in mine.Riders do
		if Riders.Of(rider.Player) == rider then
			table.insert(players, rider.Player)
		end
	end

	return players
end

local function sequence(mine: Types.Scene)
	local deadline = os.clock() + Config.SeatTimeout

	while next(mine.Awaiting) and os.clock() < deadline and scene == mine do
		task.wait()
	end

	mine.Open = false
	table.clear(mine.Awaiting)

	if scene ~= mine then return end

	local times = mine.Times
	local start = workspace:GetServerTimeNow() + Config.Wait

	for _, space in mine.Spaces do
		Opening.WritePlan(space.Room, { Start = start, Close = times.Close, Seal = times.Seal, Rise = times.Rise })
	end

	task.wait(Config.Wait + Opening.Length(times))
	if scene ~= mine then return end

	for _, space in mine.Spaces do
		Rooms.Finish(space.Room, space.Rest)
	end

	OpeningService.Risen:Fire(aboard(mine))

	task.wait(Opening.Config.Reveal.Free)
	if scene ~= mine then return end

	local players = aboard(mine)

	mine.Done = true

	for _, rider in mine.Riders do
		Riders.Release(rider)
	end

	OpeningService.Finished:Fire(players)
end

local function assign(players: { Player }, spaces: { Types.Space }, options: Types.Options): ({ Types.Seat }, string?)
	local seats: { Types.Seat } = {}
	local taken: { [Types.Space]: boolean } = {}
	local problem: string? = nil

	local function spaceFor(player: Player): Types.Space?
		local platform = options.At and options.At[player]

		for _, space in spaces do
			if taken[space] then continue end
			if not options.At or (platform and space.Room:IsDescendantOf(platform)) then return space end
		end

		return nil
	end

	for _, player in players do
		local unfit = Riders.Problem(player, options.Await)
		local space = not unfit and spaceFor(player)

		if space then
			taken[space] = true
			table.insert(seats, { Player = player, Room = space.Room, Rest = space.Rest, Raised = space.Raised })
		else
			problem = unfit or `there's no room left for {player.Name}`
		end
	end

	return seats, problem
end

function OpeningService:Gather(players: { Player }, options: Types.Options?): (number, string?)
	self:Stop()

	local given: Types.Options = options or {}

	if given.Root then
		self:Raise(given.Root)
	end

	local spaces = Rooms.Spaces(given.Root or workspace)

	if #spaces == 0 then
		return 0, `there's no usable {Opening.Config.Room} to play it in`
	end

	local seats, problem = assign(players, spaces, given)
	if #seats == 0 then return 0, problem end

	local times = table.clone(Opening.Config.Times)
	times.Rise = given.Rise or times.Rise

	local mine: Types.Scene = {
		Spaces = spaces,
		Seats = seats,
		Riders = {},
		Awaiting = {},
		Times = times,
		Open = true,
		Begun = false,
		Done = false,
		Connections = {},
	}

	scene = mine

	for _, space in spaces do
		Rooms.Lower(space.Room, space.Rest)

		table.insert(mine.Connections, space.Room.Destroying:Connect(function()
			if scene ~= mine then return end

			if mine.Done then
				forget(mine)
			else
				close(mine, true)
			end
		end))
	end

	seatAll(mine)

	return #seats, problem
end

function OpeningService:Begin(): boolean
	local mine = scene
	if not mine or mine.Begun then return false end

	mine.Begun = true
	task.spawn(sequence, mine)

	return true
end

function OpeningService:Play(players: { Player }, options: Types.Options?): (number, string?)
	local seated, problem = self:Gather(players, options)

	if seated > 0 then
		self:Begin()
	end

	return seated, problem
end

function OpeningService:Stop(): boolean
	local mine = scene
	if not mine then return false end

	close(mine, false)

	return true
end

function OpeningService:Expects(player: Player): boolean
	return Riders.Of(player) ~= nil or (scene ~= nil and scene.Awaiting[player] == true)
end

function OpeningService:Raise(root: Instance)
	for _, space in Rooms.Spaces(root) do
		if not space.Raised and not (scene and Rooms.Has(scene.Spaces, space.Room)) then
			Rooms.Raise(space.Room, space.Rest)
		end
	end
end

function OpeningService:Init()
	Jloader.GetService("MapService").Anchored:Connect(function(name: string)
		local root = Jloader.GetService("MapService"):Root(name)

		if root then
			self:Raise(root)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		local rider = Riders.Of(player)

		if rider then
			Riders.Release(rider)
		end
	end)
end

return OpeningService
