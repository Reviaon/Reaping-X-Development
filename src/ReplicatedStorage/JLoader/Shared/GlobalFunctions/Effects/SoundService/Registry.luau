local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("./Config")
local SoundTypes = require("../SoundTypes")

type Index = { [string]: SoundTypes.Entry }

local Registry = {
	Index = nil :: Index?,
	Sorted = {} :: { string },
	Last = {} :: { [string]: number },
	Cycles = setmetatable({} :: { [any]: { [string]: number } }, { __mode = "k" }),
	Shared = {},
	Rng = Random.new(),
}

local function Join(Prefix: string, Name: string): string
	return if Prefix == "" then Name else Prefix .. Config.Separator .. Name
end

local function Flatten(Group: SoundTypes.Group, Prefix: string, Index: Index)
	for Name, Value in Group do
		local Path = Join(Prefix, Name)

		if (Value :: any).Ids ~= nil then
			Index[Path] = Value :: SoundTypes.Entry
		else
			Flatten(Value :: SoundTypes.Group, Path, Index)
		end
	end
end

local function Walk(Node: Instance, Prefix: string, Index: Index)
	for _, Child in Node:GetChildren() do
		local Path = Join(Prefix, Child.Name)

		if Child:IsA("ModuleScript") then
			Flatten((require :: any)(Child) :: SoundTypes.Group, Path, Index)
		elseif Child:IsA("Folder") then
			Walk(Child, Path, Index)
		end
	end
end

local function Find(Path: { string }): Instance?
	local Node: Instance? = ReplicatedStorage

	for _, Segment in Path do
		Node = Node and Node:WaitForChild(Segment, Config.TemplateTimeout)
	end

	return Node
end

local function IdOf(Sound: Sound): number?
	return tonumber(string.match(Sound.SoundId, "(%d+)%D*$"))
end

local function Number(Instance: Instance, Name: string): number?
	local Value = Instance:GetAttribute(Name)
	return if type(Value) == "number" then Value else nil
end

local function Takes(Sounds: { Sound }, Owner: Instance): SoundTypes.Entry
	table.sort(Sounds, function(A, B)
		return A.Name < B.Name
	end)

	local Entry: SoundTypes.Entry = {
		Ids = {},
		Templates = {},
		Trim = {},
		Lasts = {},
		Pitch = Number(Owner, Config.PitchAttribute),
		StartAt = Number(Owner, Config.StartAttribute),
	}

	for _, Sound in Sounds do
		local Id = IdOf(Sound)

		if Id and not (Entry.Templates :: any)[Id] then
			table.insert(Entry.Ids, Id)
			;(Entry.Templates :: any)[Id] = Sound
			;(Entry.Trim :: any)[Id] = Number(Sound, Config.StartAttribute)
			;(Entry.Lasts :: any)[Id] = Number(Sound, Config.LastsAttribute) or Number(Owner, Config.LastsAttribute)
			Entry.Pitch = Entry.Pitch or Number(Sound, Config.PitchAttribute)
		end
	end

	return Entry
end

local function Gather(Node: Instance, Prefix: string, Index: Index)
	local Named: { [string]: { Sound } } = {}

	for _, Child in Node:GetChildren() do
		local Path = Join(Prefix, Child.Name)

		if Child:IsA("Sound") then
			local Same = Named[Path] or {}
			Named[Path] = Same
			table.insert(Same, Child)
		elseif Child:IsA("Folder") and Child:GetAttribute(Config.Variants) == true then
			local Sounds = {}

			for _, Take in Child:GetChildren() do
				if Take:IsA("Sound") then
					table.insert(Sounds, Take)
				end
			end

			Index[Path] = Takes(Sounds, Child)
		elseif Child:IsA("Folder") then
			Gather(Child, Path, Index)
		end
	end

	for Path, Sounds in Named do
		Index[Path] = Takes(Sounds, Sounds[1])
	end
end

function Registry.Build(): Index
	local Existing = Registry.Index
	if Existing then
		return Existing
	end

	local Index: Index = {}
	local Library = ReplicatedStorage:WaitForChild("Libraries"):WaitForChild(Config.Library)
	Walk(Library, "", Index)

	local Templates = Find(Config.Templates)
	if Templates then
		Gather(Templates, "", Index)
	end

	local Sorted = {}
	for Path in Index do
		table.insert(Sorted, Path)
	end
	table.sort(Sorted)

	Registry.Index = Index
	Registry.Sorted = Sorted
	return Index
end

function Registry.Get(Path: string): SoundTypes.Entry?
	return Registry.Build()[Path]
end

function Registry.Under(Path: string, Prefix: string?): boolean
	if not Prefix or Prefix == "" or Path == Prefix then
		return true
	end

	local Head = Prefix .. Config.Separator
	return string.sub(Path, 1, #Head) == Head
end

function Registry.List(Prefix: string?): { string }
	Registry.Build()

	local Found = {}
	for _, Path in Registry.Sorted do
		if Registry.Under(Path, Prefix) then
			table.insert(Found, Path)
		end
	end
	return Found
end

function Registry.ContentId(Id: number): string
	return `rbxassetid://{Id}`
end

function Registry.Ids(Path: string): { string }
	local Entry = Registry.Get(Path)
	local Ids = {}

	if Entry then
		for _, Id in Entry.Ids do
			table.insert(Ids, Registry.ContentId(Id))
		end
	end
	return Ids
end

function Registry.Numbered(Entry: SoundTypes.Entry, Number: number): number
	local Count = #Entry.Ids
	local Wanted = math.max(math.floor(Number), 1)
	local Numbers = Entry.Numbers

	if Numbers then
		local Found = table.find(Numbers, Wanted)
		if Found and Found <= Count then
			return Found
		end
	elseif Wanted <= Count then
		return Wanted
	end

	return (Wanted - 1) % Count + 1
end

function Registry.Pick(Path: string, Variant: number?, Owner: Instance?, Number: number?): number?
	local Entry = Registry.Get(Path)
	if not Entry or #Entry.Ids == 0 then
		return nil
	end

	local Count = #Entry.Ids
	local Last = Registry.Last[Path]
	local Index: number

	if Variant then
		Index = math.clamp(math.floor(Variant), 1, Count)
	elseif Number then
		Index = Registry.Numbered(Entry, Number)
	elseif Entry.Cycle then
		local Key = Owner or Registry.Shared
		local Positions = Registry.Cycles[Key]

		if not Positions then
			Positions = {}
			Registry.Cycles[Key] = Positions
		end

		Index = (Positions[Path] or 0) % Count + 1
		Positions[Path] = Index
	elseif Config.AvoidRepeat and Count > 1 and Last then
		Index = Registry.Rng:NextInteger(1, Count - 1)
		if Index >= Last then
			Index += 1
		end
	else
		Index = Registry.Rng:NextInteger(1, Count)
	end

	Registry.Last[Path] = Index
	return Entry.Ids[Index]
end

function Registry.Category(Path: string): string
	local Stop = string.find(Path, Config.Separator, 1, true)
	return if Stop then string.sub(Path, 1, Stop - 1) else Path
end

return Registry
