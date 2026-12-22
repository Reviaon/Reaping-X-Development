local CollectionService = game:GetService("CollectionService")

local Opening = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Opening")

local Types = require("./Types")

local Rooms = {}

local entries: Types.Entries = {}

local function read(entry: Types.Entry)
	entry.Rest = Opening.ReadRest(entry.Room)
	entry.Plan = Opening.ReadPlan(entry.Room)
	entry.Drawn = false
end

local function add(room: Instance)
	if entries[room] or not room:IsA("Model") then return end

	local entry: Types.Entry = { Room = room, Drawn = false }

	entry.Connection = room.AttributeChanged:Connect(function(name: string)
		if name ~= Opening.Config.Attributes.Rider then
			read(entry)
		end
	end)

	entries[room] = entry
	read(entry)
end

local function remove(room: Instance)
	local entry = entries[room]
	if not entry then return end

	if entry.Connection then
		entry.Connection:Disconnect()
	end

	entries[room] = nil
end

function Rooms.Follow()
	local tag = Opening.Config.Tag

	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)

	for _, room in CollectionService:GetTagged(tag) do
		add(room)
	end
end

function Rooms.Draw(now: number)
	for _, entry in entries do
		local rest, plan = entry.Rest, entry.Plan
		if not rest or entry.Drawn then continue end

		Opening.Apply(entry.Room, rest, plan, now)
		entry.Drawn = not plan or now > plan.Start + Opening.Length(plan) + Opening.Config.Settle
	end
end

function Rooms.All(): Types.Entries
	return entries
end

return Rooms
