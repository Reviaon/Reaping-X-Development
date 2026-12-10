local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("../Config")
local Types = require("../Types")
local Platforms = require("./Platforms")

local Lineup = {}
Lineup.__index = Lineup

function Lineup.new(stands: { Types.Stand }): Types.Lineup
	local self = { Stands = stands, Seats = {}, Warned = false }

	return setmetatable(self, Lineup) :: any
end

function Lineup.Take(self: Types.Lineup, player: Player): Types.Seat?
	local seat = self.Seats[player]
	if seat or #self.Stands == 0 then return seat end

	local taken: { [Types.Stand]: { [number]: boolean } } = {}
	local counts: { [Types.Stand]: number } = {}

	for _, other in self.Seats do
		taken[other.Stand] = taken[other.Stand] or {}
		taken[other.Stand][other.Slot] = true
		counts[other.Stand] = (counts[other.Stand] or 0) + 1
	end

	local pick = self.Stands[1]

	for _, stand in self.Stands do
		if (counts[stand] or 0) < (counts[pick] or 0) then
			pick = stand
		end
	end

	local slot = 0

	while taken[pick] and taken[pick][slot] do
		slot += 1
	end

	local new: Types.Seat = { Stand = pick, Slot = slot }
	self.Seats[player] = new

	if slot > 0 and not self.Warned then
		self.Warned = true
		warn(`[MapService] More players than the {#self.Stands} stand(s); extras are spread round the platform tops`)
	end

	return new
end

function Lineup.Fill(self: Types.Lineup, players: { Player })
	local order = table.clone(players)

	table.sort(order, function(a, b)
		return a.UserId < b.UserId
	end)

	for _, player in order do
		self:Take(player)
	end
end

function Lineup.Leave(self: Types.Lineup, player: Player)
	self.Seats[player] = nil
end

function Lineup.Occupants(self: Types.Lineup, stand: Types.Stand): { Player }
	local players: { Player } = {}

	for player, seat in self.Seats do
		if seat.Stand == stand then
			table.insert(players, player)
		end
	end

	return players
end

function Lineup.Spot(self: Types.Lineup, player: Player, character: Model): CFrame?
	local seat = self:Take(player)
	if not seat then return nil end

	local stand = seat.Stand
	local at = stand.Position

	if seat.Slot > 0 then
		local step = (seat.Slot - 1) % Config.RingSlots + 0.5 * ((seat.Slot - 1) // Config.RingSlots)
		local angle = step * math.pi * 2 / Config.RingSlots
		local offset = stand.Facing:VectorToWorldSpace(Vector3.new(math.sin(angle), 0, math.cos(angle)) * Config.RingRadius)

		at = Platforms.Top(stand.Platform, at + offset)
	end

	local lift = Jloader.GlobalFunctions.CharacterService.RootHeight(character)

	return CFrame.new(at + Vector3.new(0, lift, 0)) * stand.Facing
end

return Lineup
