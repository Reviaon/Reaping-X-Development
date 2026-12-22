--[[@
	**DoorService**: doors in the arenas' maps swing open and shut, so nobody has to go through the glass and be heard
	- **Which** (`Doorways`): when a map is built, every model a `Libraries/DoorLibrary` kind describes becomes a door. A new kind of door is a new module there, with no change here
	- **Double doors:** each leaf is its own door, with its own prompt on it, so a player works the one nearest them (Jae)
	- **Opening** (`Toggle`): Roblox's own prompt on the leaf, moving with it. The door swings away from whoever opens it, or toward them where there's no room, as far as there's room (`Clearance`). It stays as it's left
	- **Swinging** (`Swing`): the server writes a plan of server times, every client draws it (`DoorHandler`), and the server puts the leaf at its end as it finishes. A leaf passes through bodies while it swings, and is solid again once nobody is standing in it
	- **The hand on it** (`Pushed`): tells every other client who opened or shut which door, so they put that player's hand on the door (`DoorPushHandler`); the door starts `Lead` after the prompt so the hand is there first
	- **Silent:** a door makes no sound and gives nobody away
	- **A reused map** has its doors shut again
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Clearance = require("@self/Clearance")
local Config = require("@self/Config")
local Doorways = require("@self/Doorways")
local Leaf = require("@self/Leaf")
local Swing = require("@self/Swing")
local Types = require("@self/Types")

local DoorService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Remote = { "Pushed" } },
})

local GlobalFunctions = Jloader.GlobalFunctions

local doorways: { Types.Doorway } = {}
local started = false

local function show(doorway: Types.Doorway)
	doorway.Prompt.ActionText = if doorway.Open then Config.Prompt.Close else Config.Prompt.Open
end

local function rest(doorway: Types.Doorway)
	doorway.Busy = true
	doorway.Prompt.Enabled = false

	task.delay(Config.Lead + doorway.Leaf.Kind.Seconds, function()
		Doorways.Place(doorway)
		doorway.Busy = false
		doorway.Prompt.Enabled = true
	end)
end

local function open(doorway: Types.Doorway, opener: Vector3): boolean
	local leaf = doorway.Leaf
	local side = Leaf.Side(leaf, opener)
	local clear = Clearance.Room(leaf, side)

	if clear < Config.Least then
		local back = Clearance.Room(leaf, -side)

		if back > clear then
			side, clear = -side, back
		end
	end

	if clear < Config.Tight then return false end

	Swing.To(leaf, clear * side)

	return true
end

local function able(player: Player, doorway: Types.Doorway): Vector3?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character.PrimaryPart
	if not character or not humanoid or humanoid.Health <= 0 or not root then return nil end

	if GlobalFunctions.CharacterService.MorphOf(character) or GlobalFunctions.StatusService:IsHitYielded(character) then return nil end
	if (root.Position - doorway.Anchor.Position).Magnitude > Config.Prompt.Reach + Config.Prompt.Slack then return nil end

	return root.Position
end

function DoorService:Toggle(doorway: Types.Doorway, opener: Vector3): boolean
	if doorway.Busy then return false end

	if doorway.Open then
		Swing.To(doorway.Leaf, 0)
	elseif not open(doorway, opener) then
		return false
	end

	doorway.Open = not doorway.Open
	show(doorway)
	rest(doorway)

	return true
end

function DoorService:Follow(root: Instance)
	doorways = Doorways.Find(root)

	for _, doorway in doorways do
		doorway.Prompt.Triggered:Connect(function(player: Player)
			local from = able(player, doorway)

			if from and self:Toggle(doorway, from) then
				DoorService.Pushed:FireExcept(player, player.Character, doorway.Prompt)
			end
		end)
	end
end

function DoorService:Reset()
	for _, doorway in doorways do
		Swing.Shut(doorway.Leaf)
		Doorways.Place(doorway)

		doorway.Open = false
		show(doorway)
	end
end

function DoorService:Load()
	if started then return end
	started = true

	local MapService = Jloader.GetService("MapService")

	local function follow(map: string)
		local root = MapService:Root(map)

		if root then
			self:Follow(root)
		end
	end

	MapService.Built:Connect(follow)
	MapService.Reused:Connect(function()
		self:Reset()
	end)

	local current = MapService:Current()

	if current then
		follow(current)
	end
end

return DoorService
